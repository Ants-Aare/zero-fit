// `fix` and `bounds`: fixed parameters are exact and leave the degrees of freedom; bounds keep a parameter in range.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": close
#import "/src/lib/zero/src/zero.typ": zi
#import "/src/lib/zero-calc/src/zero-calc.typ" as zcalc
#set page(width: auto, height: auto, margin: 1pt)

#let x = (1, 2, 3, 4, 5, 6)
#let y = (2.9, 5.1, 7.0, 8.8, 11.2, 13.1)

// a line through the origin: a = Σxy / Σx², one degree of freedom more
#let origin = regression.linear(x, y, fix: (b: 0))
#close(origin.fit.values.a, x.zip(y).map(((u, v)) => u * v).sum() / x.map(u => u * u).sum(), rtol: 1e-9)
#assert.eq(origin.fit.values.b, 0.0)
#assert.eq(origin.dof, 5)
#assert.eq(origin.fit.errors.b, 0.0)
#assert.eq(origin.fit.fixed, ("b",))
#let s = calc.sqrt(x.zip(y).map(((u, v)) => calc.pow(v - origin.fit.values.a * u, 2)).sum() / 5)
#close(origin.fit.errors.a, s / calc.sqrt(x.map(u => u * u).sum()), rtol: 1e-6)
#assert.eq(zcalc.to-uncertainty(origin.b), none)

// fixed values are converted to the unit of the parameter; `K_M` works for `K-M`
#let t = x.map(zi.s)
#close(regression.linear(t, y.map(zi.m), fix: (b: zi.cm(50))).fit.values.b, 0.5)
#let mm = regression.michaelis-menten((0.5, 1, 2, 4, 8, 16), (2.0, 3.4, 4.9, 6.8, 8.0, 8.8), fix: (K_M: 2))
#assert.eq(mm.fit.values.K-M, 2.0)
#assert.eq(mm.dof, 5)

// custom models and polynomials
#let c = regression.custom($y = a x + b$, x, y, fix: (b: 0))
#close(c.fit.values.a, origin.fit.values.a, rtol: 1e-9)
#let q = regression.quadratic(x, x.map(u => 2 * u * u + 3 * u + 1), fix: (c: 1))
#close(q.fit.values.a, 2, rtol: 1e-9)
#close(q.fit.values.b, 3, rtol: 1e-9)

// bounds that aren't reached change nothing
#let decay = ((0, 10, 20, 30, 40), (1.00, 0.62, 0.37, 0.23, 0.14))
#let open = regression.exponential(..decay)
#for range in ((-1, 0), (-1, none), (none, 0)) {
  let bounded = regression.exponential(..decay, bounds: (b: range))
  close(bounded.fit.values.b, open.fit.values.b, rtol: 1e-7, what: repr(range))
  close(bounded.fit.errors.b, open.fit.errors.b, rtol: 1e-4, what: repr(range))
  assert.eq(bounded.dof, open.dof)
}
// bounds that are reached hold the parameter there
#close(regression.exponential(..decay, bounds: (b: (-0.04, none))).fit.values.b, -0.04, rtol: 1e-6)
#close(regression.exponential(..decay, bounds: (b: (none, -0.06))).fit.values.b, -0.06, rtol: 1e-6)
#close(regression.exponential(..decay, bounds: (b: (-1, -0.06))).fit.values.b, -0.06, rtol: 1e-6)
#close(regression.exponential(..decay, bounds: (b: (-0.04, 0))).fit.values.b, -0.04, rtol: 1e-6)
// a start value outside the bounds is moved inside
#close(regression.exponential(..decay, bounds: (b: (-1, 0)), guess: (b: 3)).fit.values.b, open.fit.values.b, rtol: 1e-6)
// with quantities
#let bt = regression.exponential(decay.at(0).map(zi.s), decay.at(1), bounds: (b: (zi.declare("min^-1")(-2.4), none)))
#close(bt.fit.values.b, -0.04, rtol: 1e-6)

// fixed and bounded together, weighted, and in `map` and the display
#let both = regression.dose-response(
  (0.01, 0.03, 0.1, 0.3, 1, 3, 10, 30, 100),
  (6.1, 7.6, 13.2, 26.1, 51.1, 72.5, 87.8, 90.3, 93.4),
  fix: (bottom: 0, top: 100),
  bounds: (hill: (0.5, 2)),
  yerr: 1,
)
#assert.eq(both.dof, 7)
#assert(both.fit.values.hill >= 0.5 and both.fit.values.hill <= 2)
#let (_, ys) = map(both, x: 1)
#assert(zcalc.to-uncertainty(ys.first()) > 0)
#let _ = display.table(both)

// fixed parameters are zero-calc constants: exact, and they never limit the precision of a calculation
#import "/src/lib/zero/src/zero.typ": impl
#let meta(q) = impl.utility.retrieve-metadata(q)
#assert.eq(meta(both.top).at("constant", default: false), true)
#assert.eq(meta(both.ec50).at("constant", default: false), false)
#assert.eq(zcalc.to-uncertainty(both.top), none)
#assert.eq(zcalc.to-float(both.top), 100.0)
#assert.eq(meta(zcalc.mul(both.top, "2.123456")).round, meta(zcalc.mul(zcalc.const(100), "2.123456")).round)
#assert.ne(meta(zcalc.mul(both.top, "2.123456")).round, meta(zcalc.mul("100.0", "2.123456")).round)
#assert.eq(meta(zcalc.sub(both.top, both.bottom)).at("constant", default: false), true)
#assert.eq(meta(origin.b).at("constant", default: false), true)
