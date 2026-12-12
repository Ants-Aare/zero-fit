///[skip]
// Models where the default starting point (all parameters 1) is poor.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#set page(width: auto, height: auto, margin: 1pt)

// exponential decay with offset, decaying rate
#let d = fixtures.decay
#matches(regression.custom($y(t) = A e^(-k t) + c$, d.x, d.y), d.ref.ols)
#matches(regression.custom($y(t) = A e^(-k t) + c$, d.x, d.y, yerr: d.yerr), d.ref.wls)
#matches(regression.custom($y(t) = A exp(-k t) + c$, d.x, d.y), d.ref.ols)

// Hill equation, non-integer exponent
#let h = fixtures.hill
#matches(regression.custom($y = 1/(1 + (K/x)^n)$, h.x, h.y), h.ref.ols, error-rtol: 1e-4)

// Gaussian peak away from the default start: works from the multi-start,
// and from a rough guess
#let g = fixtures.gaussian
#let model = $y = A e^(-(x - mu)^2 / (2 sigma^2))$
#let names = ("A", "mu", "sigma")
#let gfit = regression.custom(model, g.x, g.y, guess: (mu: 5))
#close(gfit.fit.values.A, g.ref.ols.values.at(0), rtol: 1e-6)
#close(gfit.fit.values.mu, g.ref.ols.values.at(1), rtol: 1e-6)
#close(calc.abs(gfit.fit.values.sigma), g.ref.ols.values.at(2), rtol: 1e-6)
#close(gfit.fit.r-squared, g.ref.ols.r-squared)

// sine: frequency needs a guess (many local minima)
#let s = fixtures.sine
#let sfit = regression.custom($y = A sin(omega x + phi)$, s.x, s.y, guess: (A: 2, omega: 1.2, phi: 0.3))
#matches(sfit, s.ref.ols, error-rtol: 1e-4)
