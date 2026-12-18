// `guess`: start values for every regression.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#set page(width: auto, height: auto, margin: 1pt)

// a start value never changes where a well-posed fit ends up
#let e = fixtures.exponential
#for guess in ((a: 3, b: -0.6), (b: -2), (a: 100), (a: zi.m(3)), (:)) {
  matches(regression.exponential(e.x, e.y, yerr: e.yerr, guess: guess), e.ref.wls)
}
#let p = fixtures.power
#matches(regression.power(p.x, p.y, guess: (a: 1, b: 1)), p.ref.ols)
#let l = fixtures.logarithmic
#matches(regression.logarithmic(l.x, l.y, guess: (a: -5)), l.ref.ols)
#let q = fixtures.cubic
#matches(regression.polynomial(q.x, q.y, degree: 3, guess: (d: 3)), q.ref.ols)
#let d = fixtures.linear
#matches(regression.linear(d.x, d.y, guess: (a: 2.5, b: 1.2)), d.ref.ols)

// custom models: the guess decides between local minima of a sine
#let s = fixtures.sine
#let model = $y = A sin(omega x + phi)$
#matches(regression.custom(model, s.x, s.y, guess: (A: 2, omega: 1.2, phi: 0.3)), s.ref.ols, error-rtol: 1e-4)
// `_` and `-` both name K-M
#let m = fixtures.michaelis_menten
#for guess in ((K_M: 1), (K-M: 1)) {
  matches(regression.custom($v(S) = (V S)/(K_M + S)$, m.x, m.y, guess: guess), m.ref.ols)
}
