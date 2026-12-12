#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#set page(width: auto, height: auto, margin: 1pt)

#let d = fixtures.logarithmic
#matches(regression.logarithmic(d.x, d.y), d.ref.ols)
#matches(regression.logarithmic(d.x, d.y, yerr: d.yerr), d.ref.wls)
#matches(regression.logarithmic(d.x, d.y, xerr: d.xerr, yerr: d.yerr), d.ref.ev)

// equivalent to a linear fit against ln(x)
#let l = regression.linear(d.x.map(calc.ln), d.y)
#close(regression.logarithmic(d.x, d.y).fit.values.a, l.fit.values.a)
#close(regression.logarithmic(d.x, d.y).fit.errors.b, l.fit.errors.b)
