// Data exactly on the model: zero residuals, R² = 1, no uncertainty.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#import "/src/lib/zero-calc/src/zero-calc.typ" as zcalc
#set page(width: auto, height: auto, margin: 1pt)

#let xs = (1, 2, 3, 4, 5)
#let r = regression.linear(xs, xs.map(x => 3 * x - 1))
#close(r.fit.values.a, 3)
#close(r.fit.values.b, -1, atol: 1e-12)
#close(r.fit.r-squared, 1)
#close(r.fit.errors.a, 0, atol: 1e-12)
#assert.eq(zcalc.to-uncertainty(r.a), none)

// constant data: R² is defined as 1
#let c = regression.linear(xs, (2, 2, 2, 2, 2))
#close(c.fit.values.a, 0, atol: 1e-14)
#close(c.fit.r-squared, 1)

// exact data with uncertainties: χ² = 0
#let w = regression.exponential(xs, xs.map(x => 2 * calc.exp(0.3 * x)), yerr: 0.1)
#close(w.fit.chi-squared, 0, atol: 1e-16)
#close(w.fit.values.b, 0.3, rtol: 1e-9)

// minimal number of points: one more than parameters
#let m = regression.quadratic((0, 1, 2, 3), (1, 2.1, 4.9, 10.2))
#assert.eq(m.dof, 1)
