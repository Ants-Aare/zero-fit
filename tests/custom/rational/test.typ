// Rational functions through custom models.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#set page(width: auto, height: auto, margin: 1pt)

#let d = fixtures.rational
#matches(regression.custom($y = a/(x + b)$, d.x, d.y), d.ref.ols)
#matches(regression.custom($y = a/(x + b)$, d.x, d.y, yerr: d.yerr), d.ref.wls)

// rational function through the origin: y = a x / (1 + b x)
#let xs = (0, 0.5, 1, 2, 3, 5, 8, 12)
#let ys = xs.map(x => 4 * x / (1 + 0.6 * x))
#let r = regression.custom($y = (a x)/(1 + b x)$, xs, ys)
#close(r.fit.values.a, 4, rtol: 1e-8)
#close(r.fit.values.b, 0.6, rtol: 1e-8)
#close(r.fit.r-squared, 1)

// (1,1) rational with offset: y = (a x + b)/(x + c)
#let ys2 = xs.map(x => (3 * x + 1) / (x + 2))
#let r2 = regression.custom($y = (a x + b)/(x + c)$, xs, ys2)
#close(r2.fit.values.a, 3, rtol: 1e-7)
#close(r2.fit.values.b, 1, rtol: 1e-6)
#close(r2.fit.values.c, 2, rtol: 1e-6)
