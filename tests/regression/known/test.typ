// zfit.regression.known.<model>: regressions from given parameter values, used like fits.
#import "/src/zero-fit.typ": *
#import "/src/zero-fit.typ" as zfit
#import "/tests/util.typ": close
#import "/src/lib/zero/src/zero.typ": zi
#import "/src/lib/zero-calc/src/zero-calc.typ" as zcalc
#let read = impl.utility.read-value

// the values and uncertainties as given, independent parameters without a covariance
#let reg = regression.known.linear(a: "-0.251+-0.01", b: "0.00419+-0.000452")
#assert.eq(reg.model, "linear")
#assert.eq(reg.fit.names, ("a", "b"))
#assert.eq((read(reg.a).float, read(reg.a).uncertainty), (-0.251, 0.01))
#close(read(reg.b).uncertainty, 0.000452)
#close(reg.fit.covariance.at(0).at(0), 1e-4)
#assert.eq(reg.fit.covariance.at(0).at(1), 0.0)
#assert.eq((reg.dof, reg.method, reg.r-squared, reg.fit.data.x), (none, none, none, ()))

// map: y = a x + b with the uncertainty of the line; x for a y
#let (_, ys) = map(reg, x: (2,))
#close(read(ys.first()).float, -0.251 * 2 + 0.00419)
#close(read(ys.first()).uncertainty, calc.sqrt(calc.pow(2 * 0.01, 2) + calc.pow(0.000452, 2)))
#let (xs, _) = map(reg, y: 0.5)
#close(read(xs.first()).float, (0.5 - 0.00419) / -0.251)
// derive: the slope of a known line is the constant a with its uncertainty
#let slope = derive(reg)
#assert.eq((slope.model, read(slope.a).float, read(slope.a).uncertainty), ("constant", -0.251, 0.01))

// the parameters are zero-calc quantities, ready for calculations
#close(read(zcalc.mul(reg.a, 2)).float, -0.502)

// a covariance replaces the uncertainties; dof and R² are kept
#let cov = ((0.04, -0.01), (-0.01, 0.09))
#let c = regression.known.linear(a: 2, b: 1, covariance: cov, dof: 5, r-squared: 0.98)
#assert.eq(c.fit.covariance, ((0.04, -0.01), (-0.01, 0.09)))
#close(c.fit.errors.a, 0.2)
#assert.eq((c.dof, c.fit.r-squared), (5, 0.98))
#let (_, ys) = map(c, x: (3,))
#close(read(ys.first()).uncertainty, calc.sqrt(9 * 0.04 - 6 * 0.01 + 0.09))
// with dof: Student's t (t(0.975, 5) = 2.5706)
#let (_, wide) = map(c, x: (3,), confidence: 95%)
#close(read(wide.first()).uncertainty, read(ys.first()).uncertainty * 2.570581835636314, rtol: 1e-9)

// units: from x-unit and y-unit (quantities converted to them), else the parameters' own
#let u = regression.known.linear(a: zi.declare("cm s^-1")("200+-10"), b: zi.cm(50), x-unit: zi.s, y-unit: zi.m)
#close(read(u.a).float, 2)
#close(read(u.a).uncertainty, 0.1)
#close(read(u.b).float, 0.5)
#let own = regression.known.custom($y(t) = A e^(-k t)$, A: zi.m("2.0+-0.1"), k: "0.31+-0.02")
#assert.eq(own.fit.names, ("A", "k"))
#assert(read(own.A).unit != none)
#assert.eq(read(own.k).unit, none)

// the model from the parameters: polynomial degree, dose-response with log doses, Gaussian offset
#assert.eq(regression.known.polynomial(a: 1, b: 2, c: 3, d: 4).fit.plugin-model, (preset: "polynomial", degree: 3))
#assert.eq(regression.known.dose-response(bottom: 0, top: 100, log-ec50: 0.1, hill: 1).fit.names.at(2), "log-ec50")
#assert.eq(regression.known.gaussian(A: 1, mu: 0, sigma: 1, y0: 0.2).fit.names.len(), 4)
#assert.eq(regression.known.michaelis-menten(V_max: 5, K_M: 2).fit.names, ("V-max", "K-M"))
#let (_, v) = map(regression.known.michaelis-menten(V_max: 5, K_M: 2), x: 2, float: true)
#close(v.first(), 2.5)

// a domain for sampling; floats
#let d = regression.known.exponential(a: 1, b: -0.5, domain: (0, 4))
#assert.eq(d.fit.x-range, (0.0, 4.0))
#let (xs, _) = map(d, samples: 5, float: true)
#assert.eq(xs, (0.0, 1.0, 2.0, 3.0, 4.0))
#let f = zfit.floats.regression.known.linear(a: "-0.251+-0.01", b: 1)
#assert.eq((f.a, f.b, f.uncertainties), (-0.251, 1.0, (a: 0.01, b: none)))

// every model of zfit.regression, with the model name of a fit
#for (name, args) in (
  quadratic: (a: 1, b: 2, c: 3),
  logarithmic: (a: 1, b: 2),
  power: (a: 1, b: 2),
  logistic: (K: 1, r: 2, x0: 3),
  gompertz: (A: 1, mu: 2, lambda: 3),
) {
  let reg = dictionary(regression.known).at(name)(..args)
  assert.eq(reg.model, name)
  assert.eq(reg.fit.names, args.keys())
}
