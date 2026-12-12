#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#set page(width: auto, height: auto, margin: 1pt)

#let d = fixtures.quadratic
#let r = regression.quadratic(d.x, d.y)
#matches(r, d.ref.ols)
#assert.eq(r.model, "quadratic")
#matches(regression.quadratic(d.x, d.y, yerr: d.yerr), d.ref.wls)
#matches(regression.quadratic(d.x, d.y, xerr: d.xerr, yerr: d.yerr), d.ref.ev)

// quadratic is polynomial of degree 2
#matches(regression.polynomial(d.x, d.y, degree: 2), d.ref.ols)
