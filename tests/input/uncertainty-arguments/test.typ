// xerr / yerr arguments: arrays, single values, quantities, overriding.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#set page(width: auto, height: auto, margin: 1pt)

#let d = fixtures.linear

// one value for all points equals an array of that value
#let one = regression.linear(d.x, d.y, yerr: 0.4)
#let many = regression.linear(d.x, d.y, yerr: (0.4,) * d.x.len())
#assert.eq(one.fit.values, many.fit.values)
#assert.eq(one.fit.errors, many.fit.errors)
#assert.eq(one.method, "weighted least squares")

// constant weights give the OLS line (but absolute uncertainties)
#close(one.fit.values.a, d.ref.ols.values.at(0))

// quantities as uncertainties, converted to the unit of the values
#let q = regression.linear(d.x, d.y.map(zi.m), yerr: d.yerr.map(e => zi.mm(e * 1000)))
#matches(q, d.ref.wls)
#let q1 = regression.linear(d.x, d.y.map(zi.m), yerr: zi.cm(40))
#assert.eq(q1.fit.values, one.fit.values)

// explicit uncertainties override the ones in the values
#let ys = d.y.map(y => zi.m(str(y) + "+-5"))
#matches(regression.linear(d.x, ys, yerr: d.yerr), d.ref.wls)

// 0 ignores the uncertainties in the values -> ordinary least squares
#matches(regression.linear(d.x, ys, yerr: 0), d.ref.ols)
#matches(regression.linear(d.x, d.y, xerr: 0, yerr: 0), d.ref.ols)

// negative uncertainties are taken as their absolute value
#matches(regression.linear(d.x, d.y, yerr: d.yerr.map(e => -e)), d.ref.wls)

// only x uncertainties -> effective variance
#matches(regression.linear(d.x, d.y, xerr: d.xerr), d.ref.evx)
