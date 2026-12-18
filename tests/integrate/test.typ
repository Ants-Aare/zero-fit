// zfit.integrate against SciPy (quad, with numeric gradients) and NumPy (trapezoid).
#import "/src/zero-fit.typ": *
#import "/src/zero-fit.typ" as zfit
#import "/tests/util.typ": close, same-unit, unit-of
#import "/src/lib/zero/src/zero.typ": zi
#let read = impl.utility.read-value

// a fit: the one-compartment curve of an oral dose; area and uncertainty from the covariance
#let t = (0, 0.5, 1, 2, 4, 6, 8, 12)
#let c = (0, 4.1, 6.2, 7.0, 5.1, 3.2, 2.0, 0.8)
#let reg = regression.custom($c(t) = A (e^(-k t) - e^(-k_a t))$, t, c, yerr: 0.3, guess: (A: 10, k: 0.25, k_a: 1.5), x-unit: "h", y-unit: "mg L^-1")
#let auc = read(integrate(reg, from: 0, to: 12))
#close(auc.float, 41.37206508707514, rtol: 1e-9)
#close(auc.uncertainty, 1.4632277077055478, rtol: 1e-6)
#assert(same-unit(auc.unit, unit-of(zi.declare("mg h L^-1")(1))))
// the default bounds: the measured range
#assert.eq(read(integrate(reg)).float, auc.float)
// bounds in another unit are converted
#close(read(integrate(reg, from: 0, to: zi.declare("min")(720))).float, auc.float, rtol: 1e-12)

// a known exponential: a (e^(b T) − 1)/b with g = ∂/∂(a, b) and the given covariance
#let e = regression.known.exponential(a: 2, b: -0.3, covariance: ((0.01, 0.001), (0.001, 0.0004)), domain: (0, 5))
#let r = read(integrate(e))
#close(r.float, 5.179132265677135, rtol: 1e-12)
#close(r.uncertainty, 0.39568942931735335, rtol: 1e-9)
// reversed bounds: the negative area; an uncertain bound adds (f(b) σ_b)²
#close(floats.integrate(e, from: 5, to: 0), -5.179132265677135, rtol: 1e-12)
#close(read(integrate(e, from: 0, to: "5+-0.1")).uncertainty, 0.39819794977901046, rtol: 1e-9)
// confidence: the factor of the fit (Student's t) or of the points (normal)
#let fit-dof = integrate(reg, from: 0, to: 12, confidence: 95%)
#close(read(fit-dof).uncertainty / auc.uncertainty, 2.570581835636314, rtol: 1e-9)

// polynomials exactly: ∫_0^2 (1.5 x² − 2 x + 0.5) dx = 1
#close(floats.integrate(regression.known.quadratic(a: 1.5, b: -2, c: 0.5), from: 0, to: 2), 1, rtol: 1e-12)
// derivatives integrate back: ∫_0^1 f'(x) dx = f(1) − f(0)
#let q = regression.quadratic((0, 0.2, 0.4, 0.6, 0.8, 1.0), (1.02, 2.73, 3.65, 3.84, 3.18, 1.88))
#let (_, ends) = map(q, x: (0, 1), float: true)
#close(floats.integrate(derive(q), from: 0, to: 1), ends.at(1) - ends.at(0), rtol: 1e-12)

// points: the trapezoidal rule, uncertainties from y (weights (x_(i+1) − x_(i−1))/2) and x
#let p = read(integrate(t, c, yerr: 0.3))
#close(p.float, 41.4, rtol: 1e-12)
#close(p.uncertainty, 1.4735162028291375, rtol: 1e-12)
#close(read(integrate(t, c, xerr: 0.05)).uncertainty, 0.25313040078767496, rtol: 1e-6)
// cut at bounds between the points, linear in between
#close(floats.integrate(t, c, from: 0.75, to: 5), 24.74375, rtol: 1e-12)
// unsorted points, quantities and units
#let q-points = integrate((2, 0, 1).map(zi.s), (4, 0, 1).map(zi.m))
#close(read(q-points).float, 3)
#assert(same-unit(read(q-points).unit, unit-of(zi.declare("m s")(1))))
#close(floats.integrate(t, c, confidence: 95%), 41.4)
