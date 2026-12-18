// `method` overrides the automatic choice; linearised methods against
// scipy fits of the transformed data.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#set page(width: auto, height: auto, margin: 1pt)

// --- explicit methods: same results as the automatic pick for that data ---
#let d = fixtures.linear
#let all = (xerr: d.xerr, yerr: d.yerr)
// ordinary ignores every uncertainty
#matches(regression.linear(d.x, d.y, ..all, method: "ordinary"), d.ref.ols)
// weighted ignores the x uncertainties
#matches(regression.linear(d.x, d.y, ..all, method: "weighted"), d.ref.wls)
#matches(regression.linear(d.x, d.y, ..all, method: "effective-variance"), d.ref.ev)
#matches(regression.linear(d.x, d.y, xerr: d.xerr, method: "effective-variance"), d.ref.evx)
#matches(regression.linear(d.x, d.y, ..all, method: auto), d.ref.ev)
// uncertainties in the values are treated the same way
#let ys = range(d.x.len()).map(i => str(d.y.at(i)) + "+-" + str(d.yerr.at(i)))
#matches(regression.linear(d.x, ys, method: "ordinary"), d.ref.ols)

// every model, custom ones included
#let q = fixtures.quadratic
#matches(regression.quadratic(q.x, q.y, xerr: q.xerr, yerr: q.yerr, method: "weighted"), q.ref.wls)
#let m = fixtures.michaelis_menten
#let mm = $v(S) = (V S)/(K_M + S)$
#matches(regression.custom(mm, m.x, m.y, yerr: m.yerr, method: "ordinary"), m.ref.ols)
#matches(regression.custom(mm, m.x, m.y, xerr: m.xerr, yerr: m.yerr, method: "weighted"), m.ref.wls)

// --- linearisations ------------------------------------------------------------
#let e = fixtures.exponential
#matches(regression.exponential(e.x, e.y, method: "log-linear"), e.ref.linearised-ols)
#matches(regression.exponential(e.x, e.y, yerr: e.yerr, method: "log-linear"), e.ref.linearised-wls)
#matches(
  regression.exponential(e.x, e.y, xerr: e.xerr, yerr: e.yerr, method: "log-linear"),
  e.ref.linearised-ev,
  error-rtol: 1e-4,
)
// negative amplitude: ln|y|, the sign carries over to a
#let n = fixtures.exponential_negative
#matches(regression.exponential(n.x, n.y, method: "log-linear"), n.ref.linearised-ols)

#let p = fixtures.power
#matches(regression.power(p.x, p.y, method: "log-log"), p.ref.linearised-ols)
#matches(regression.power(p.x, p.y, yerr: p.yerr, method: "log-log"), p.ref.linearised-wls)
#matches(regression.power(p.x, p.y, xerr: p.xerr, yerr: p.yerr, method: "log-log"), p.ref.linearised-ev, error-rtol: 1e-4)

// the linearisation is a different estimate than the direct fit ...
#let direct = regression.exponential(e.x, e.y)
#let linear = regression.exponential(e.x, e.y, method: "log-linear")
#assert(calc.abs(direct.fit.values.b - linear.fit.values.b) > 1e-4)
// ... and the direct fit has the smaller sum of squares
#let ssr(r) = r.fit.residuals.map(v => v * v).sum()
#assert(ssr(direct) < ssr(linear))
// for exact data both are exact
#let xs = (0.5, 1, 2, 3, 5)
#let exact = regression.exponential(xs, xs.map(x => 2 * calc.exp(-0.4 * x)), method: "log-linear")
#close(exact.fit.values.a, 2, rtol: 1e-12)
#close(exact.fit.values.b, -0.4, rtol: 1e-12)
#let exact = regression.power(xs, xs.map(x => 3 * calc.pow(x, 1.5)), method: "log-log")
#close(exact.fit.values.a, 3, rtol: 1e-12)
#close(exact.fit.values.b, 1.5, rtol: 1e-12)

// map, display and units work the same with linearised results
#let (_, ys) = map(linear, x: 2, float: true)
#close(ys.first(), linear.fit.values.a * calc.exp(2 * linear.fit.values.b), rtol: 1e-12)
#assert.eq(type(display.equation(linear)), content)
#import "/src/lib/zero/src/zero.typ": zi
#let with-units = regression.exponential(e.x, e.y, x-unit: zi.s, y-unit: zi.m, method: "log-linear")
#assert(same-unit(unit-of(with-units.b), unit-of(zi.declare("s^-1")())))
