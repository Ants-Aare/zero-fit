// `floats`: the API with `float: true` as the default, e.g. `#import "@preview/zero-fit:0.7.1": floats as zfit`.
#import "/src/zero-fit.typ" as zfit
#import "/src/zero-fit.typ": floats
#import "/tests/util.typ": close
#import "/src/lib/zero/src/zero.typ": zi
#set page(width: auto, height: auto, margin: .5em)

#let x = (0, 1, 2, 3, 4).map(zi.s)
#let y = (5.1, 3.0, 1.9, 1.1, 0.68)

// regressions: the same as `float: true`
#for name in ("linear", "quadratic", "exponential", "logarithmic", "power") {
  let (xs, ys) = if name in ("logarithmic", "power") { (x.slice(1), y.slice(1)) } else { (x, y) }
  let f = dictionary(floats.regression).at(name)(xs, ys)
  let q = dictionary(zfit.regression).at(name)(xs, ys, float: true)
  assert.eq(f.a, q.a, message: name)
  assert.eq(type(f.a), float, message: name)
  assert.eq(f.uncertainties, q.uncertainties, message: name)
}
#let p = floats.regression.polynomial(x, y, degree: 3)
#assert.eq(type(p.d), float)
#let c = floats.regression.custom($y = a e^(-k x)$, x, y, guess: (a: 5, k: 0.5))
#assert.eq(type(c.k), float)
// `float: false` still gives quantities
#assert.ne(type(floats.regression.exponential(x, y, float: false).a), float)

// map
#let reg = floats.regression.exponential(x, y)
#let (xs, ys) = floats.map(reg, x: (1, 2))
#assert.eq(ys, zfit.map(reg, x: (1, 2), float: true).at(1))
#assert.eq(type(floats.map(reg, y: 2).at(0).first()), float)

// statistics
#let l = (12.1, 12.4, 11.9, 12.2, 12.4).map(zi.cm)
#for name in ("average", "median", "variance", "std", "standard-error") {
  let f = dictionary(floats).at(name)(l)
  assert.eq(type(f), float, message: name)
  assert.eq(f, dictionary(zfit).at(name)(l, float: true), message: name)
}
#assert.eq(floats.percentile(l, 25%), zfit.percentile(l, 25%, float: true))
#assert.eq(floats.mode(l), zfit.mode(l, float: true))
#assert.eq(floats.weighted-average((1, 2), errors: (0.1, 0.2)), zfit.weighted-average((1, 2), errors: (0.1, 0.2), float: true))
#assert.eq(floats.covariance(l, l), zfit.covariance(l, l, float: true))
#assert.eq(type(floats.correlation((1, 2, 3), (2, 4, 7))), float)
#assert.eq(floats.summary(l), zfit.summary(l, float: true))

// the display functions work with float results
#floats.display.equation(reg) \
#floats.display.table(reg) \
#floats.display.table(floats.summary(l))
#let _ = floats.display.plot(reg)
