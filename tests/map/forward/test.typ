// map(reg) and map(reg, x: ..)
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#import "@preview/zero:0.7.1": zi
#set page(width: auto, height: auto, margin: 1pt)

#let d = fixtures.linear
#let r = regression.linear(d.x, d.y)
#let (a, b) = d.ref.ols.values

// default: 100 samples over the measured range
#let (xs, ys) = map(r)
#assert.eq(xs.len(), 100)
#close(xs.first(), 0)
#close(xs.last(), 11)
#for (x, y) in xs.zip(ys) { close(y, a * x + b) }

// samples and domain
#let (xs, ys) = map(r, domain: (-5, 20), samples: 6)
#assert.eq(xs, (-5.0, 0.0, 5.0, 10.0, 15.0, 20.0))
#close(ys.at(1), b)

// explicit x values: single value or array, plain or quantity
#let (xs, ys) = map(r, x: 2)
#assert.eq(xs, (2.0,))
#close(ys.first(), 2 * a + b)
#let (xs, ys) = map(r, x: (0, 1, 2))
#assert.eq(ys.len(), 3)

// quantities are converted to the unit of the regression
#let ru = regression.linear(d.x, d.y, x-unit: zi.s, y-unit: zi.m)
#let (xs, ys) = map(ru, x: zi.ms(2000))
#close(xs.first(), 2)
#close(ys.first(), 2 * a + b)

// every model, including custom ones
#let m = fixtures.michaelis_menten
#let c = regression.custom($v(S) = (V S)/(K_M + S)$, m.x, m.y)
#let (V, K) = m.ref.ols.values
#let (xs, ys) = map(c, x: (1, 10))
#close(ys.at(0), V / (K + 1), rtol: 1e-7)
#close(ys.at(1), V * 10 / (K + 10), rtol: 1e-7)
#for (fixture, f, ref) in (
  (fixtures.exponential, regression.exponential, x => p => p.at(0) * calc.exp(p.at(1) * x)),
  (fixtures.logarithmic, regression.logarithmic, x => p => p.at(0) * calc.ln(x) + p.at(1)),
  (fixtures.power, regression.power, x => p => p.at(0) * calc.pow(x, p.at(1))),
  (fixtures.quadratic, regression.quadratic, x => p => p.at(0) * x * x + p.at(1) * x + p.at(2)),
) {
  let (xs, ys) = map(f(fixture.x, fixture.y), x: 2.5)
  close(ys.first(), ref(2.5)(fixture.ref.ols.values), rtol: 1e-7)
}

// points where a custom model is undefined become nan instead of failing
#let s = regression.custom($y = a sqrt(x - b)$, (1, 2, 3, 4, 5), (0, 2, 2.83, 3.46, 4))
#let (xs, ys) = map(s, x: (-10, 5))
#assert(ys.first() != ys.first())
#assert(ys.last() == ys.last())
