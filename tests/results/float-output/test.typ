// `float: true`: plain floats instead of zero-calc quantities.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#import "/src/lib/zero-calc/src/zero-calc.typ" as zcalc
#set page(width: auto, height: auto, margin: .5em)

#let d = fixtures.linear
#let r = regression.linear(d.x, d.y, yerr: d.yerr, float: true)

// parameters are floats, also directly on the result
#assert.eq(type(r.a), float)
#assert.eq(r.a, r.parameters.a)
#close(r.a, d.ref.wls.values.at(0))
#close(r.b, d.ref.wls.values.at(1))
// uncertainties as floats, by parameter name
#close(r.uncertainties.a, d.ref.wls.errors.at(0), rtol: 1e-5)
#close(r.uncertainties.b, d.ref.wls.errors.at(1), rtol: 1e-5)
// statistics as floats, the rest unchanged
#close(r.r-squared, d.ref.wls.r-squared)
#close(r.chi-squared, d.ref.wls.chi-squared, rtol: 1e-5)
#close(r.reduced-chi-squared, d.ref.wls.reduced-chi-squared, rtol: 1e-5)
#assert.eq(r.dof, 10)
#assert.eq(r.method, "weighted least squares")

// the same numbers as the zero-calc output
#let z = regression.linear(d.x, d.y, yerr: d.yerr)
#assert.eq(r.a, zcalc.to-float(z.a))
#close(r.uncertainties.a, zcalc.to-uncertainty(z.a), rtol: 1e-12)
#assert.eq(r.fit, z.fit)

// unweighted: no χ²
#let o = regression.linear(d.x, d.y, float: true)
#assert.eq(o.chi-squared, none)
#assert.eq(o.reduced-chi-squared, none)
#assert.eq(type(o.r-squared), float)

// quantities in, floats out (in the units of the regression)
#let q = regression.linear(d.x.map(v => zi.ms(v * 1000)), d.y.map(zi.m), x-unit: zi.s, float: true)
#close(q.a, d.ref.ols.values.at(0))

// every regression and method
#let e = fixtures.exponential
#assert.eq(type(regression.exponential(e.x, e.y, method: "log-linear", float: true).b), float)
#assert.eq(type(regression.custom($y = a/(x + b)$, fixtures.rational.x, fixtures.rational.y, float: true).b), float)
#assert.eq(type(regression.polynomial(fixtures.cubic.x, fixtures.cubic.y, degree: 3, float: true).d), float)

// map and display work with float results
#let (xs, ys) = map(r, x: (0, 1), float: true)
#close(ys.at(1), r.a + r.b)
#display.equation(r) \
#display.table(o)
