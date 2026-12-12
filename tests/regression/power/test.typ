#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#set page(width: auto, height: auto, margin: 1pt)

#let d = fixtures.power
#matches(regression.power(d.x, d.y), d.ref.ols)
#matches(regression.power(d.x, d.y, yerr: d.yerr), d.ref.wls)
#matches(regression.power(d.x, d.y, xerr: d.xerr, yerr: d.yerr), d.ref.ev)

// exact power law, including a negative exponent
#let xs = (0.5, 1, 2, 4, 8)
#let r = regression.power(xs, xs.map(x => 3 * calc.pow(x, -0.5)))
#close(r.fit.values.a, 3, rtol: 1e-9)
#close(r.fit.values.b, -0.5, rtol: 1e-9)
