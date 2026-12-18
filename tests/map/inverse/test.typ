// map(reg, y: ..): read x from y, e.g. a calibration curve.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#set page(width: auto, height: auto, margin: 1pt)

// x -> y -> x gives the same x where the model is monotonic; in any case
// the x found must give back y.
#let roundtrip(r, xs, rtol: 1e-9, unique: true) = {
  let (_, ys) = map(r, x: xs, float: true)
  let (back, _) = map(r, y: ys, float: true)
  let (_, again) = map(r, x: back, float: true)
  for (i, x) in xs.enumerate() {
    close(again.at(i), ys.at(i), rtol: rtol, atol: 1e-9, what: r.model + " f(inverse(y))")
    if unique { close(back.at(i), x, rtol: rtol, atol: 1e-9, what: r.model + " inverse") }
  }
}

// closed-form inverses
#roundtrip(regression.linear(fixtures.linear.x, fixtures.linear.y), (0.5, 3, 10))
#roundtrip(regression.exponential(fixtures.exponential.x, fixtures.exponential.y), (0.5, 3, 4.5))
#roundtrip(regression.logarithmic(fixtures.logarithmic.x, fixtures.logarithmic.y), (2, 10, 25))
#roundtrip(regression.power(fixtures.power.x, fixtures.power.y), (1, 5, 9))

// numeric inverses (polynomial, custom)
// the cubic has a maximum near x = 1.2 and a minimum near x = 6.8
#let cubic = regression.polynomial(fixtures.cubic.x, fixtures.cubic.y, degree: 3)
#roundtrip(cubic, (0.5, 4, 9.5), unique: false)
#roundtrip(cubic, (10, 11), unique: true)
#roundtrip(regression.custom($v(S) = (V S)/(K_M + S)$, fixtures.michaelis_menten.x, fixtures.michaelis_menten.y), (
  0.3,
  2,
  20,
))
#roundtrip(regression.custom($y(t) = A e^(-k t) + c$, fixtures.decay.x, fixtures.decay.y), (1, 4))

// a parabola has two solutions: the one near the matching data point wins
#let xs = (-3, -2, -1, 0, 1, 2, 3, 4, 5)
#let q = regression.quadratic(xs, xs.map(x => x * x))
#let (left, _) = map(q, y: 4, float: true)
#close(calc.abs(left.first()), 2, rtol: 1e-9)
#let q-right = regression.quadratic((1, 2, 3, 4, 5), (1, 4, 9, 16, 25).map(float))
#let (right, _) = map(q-right, y: 4, float: true)
#close(right.first(), 2, rtol: 1e-9)

// no solution -> nan
#let (none-x, _) = map(q, y: -1, float: true)
#assert(none-x.first() != none-x.first())
#let e = regression.exponential((0, 1, 2, 3), (1, 2.7, 7.4, 20.1))
#let (neg, _) = map(e, y: -3, float: true)
#assert(neg.first() != neg.first())

// quantities: concentration from an absorbance calibration line
#let conc = (0, 0.25, 0.5, 0.75, 1.0).map(c => zi.declare("mg mL^-1")(c))
#let absorbance = (0.002, 0.151, 0.297, 0.452, 0.598)
#let cal = regression.linear(conc, absorbance)
#let (c, _) = map(cal, y: 0.35, float: true)
#close(c.first(), (0.35 - cal.fit.values.b) / cal.fit.values.a)

#let r = regression.linear(fixtures.linear.x, fixtures.linear.y, y-unit: zi.m)
#let (x1, _) = map(r, y: zi.cm(1000), float: true)
#let (x2, _) = map(r, y: 10, float: true)
#close(x1.first(), x2.first())

// the default returns zero-calc quantities with the same values as `float: true`
#import "/src/lib/zero-calc/src/zero-calc.typ" as zcalc
#let ru = regression.linear(fixtures.linear.x.map(zi.s), fixtures.linear.y.map(zi.m))
#for y in (10, (5, 10, 15), zi.cm(1000), "10.0+-0.5") {
  let (xs, ys) = map(ru, y: y)
  let (fx, fy) = map(ru, y: y, float: true)
  assert(xs.all(v => type(v) != float), message: repr(y))
  for i in range(xs.len()) {
    close(zcalc.to-float(xs.at(i)), fx.at(i), what: repr(y))
    close(zcalc.to-float(ys.at(i)), fy.at(i), what: repr(y))
  }
  assert(same-unit(unit-of(xs.first()), unit-of(zi.s(1))))
  assert(same-unit(unit-of(ys.first()), unit-of(zi.m(1))))
}
// no solution: nan
#let (none-x, _) = map(q, y: -1)
#let missing = zcalc.to-float(none-x.first())
#assert(missing != missing)
