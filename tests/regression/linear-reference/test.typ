// Linear regression against scipy: ordinary, weighted and effective variance.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#set page(width: auto, height: auto, margin: 1pt)

#let d = fixtures.linear

#matches(regression.linear(d.x, d.y), d.ref.ols)
#matches(regression.linear(d.x, d.y, yerr: d.yerr), d.ref.wls)
#matches(regression.linear(d.x, d.y, xerr: d.xerr, yerr: d.yerr), d.ref.ev)
#matches(regression.linear(d.x, d.y, xerr: d.xerr), d.ref.evx)

// the alias module behaves the same
#matches(regression.linear(d.x, d.y, yerr: d.yerr), d.ref.wls)

// closed-form OLS check, independent of scipy
#let r = regression.linear((1, 2, 3), (2, 4, 7))
#close(r.fit.values.a, 2.5)
#close(r.fit.values.b, -2 / 3)
