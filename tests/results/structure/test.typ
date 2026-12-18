// What a regression returns.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#import "/src/lib/zero-calc/src/zero-calc.typ" as zcalc
#set page(width: auto, height: auto, margin: 1pt)

#let d = fixtures.linear
#let r = regression.linear(d.x, d.y, yerr: d.yerr)

#for key in (
  "model",
  "parameters",
  "a",
  "b",
  "r-squared",
  "chi-squared",
  "reduced-chi-squared",
  "dof",
  "method",
  "fit",
) {
  assert(key in r, message: "missing " + key)
}
#assert.eq(r.model, "linear")
#assert.eq(r.parameters.keys(), ("a", "b"))
#assert.eq(r.a, r.parameters.a)
#assert.eq(r.dof, 10)

// parameters are zero-calc quantities with the fitted value and uncertainty
#close(zcalc.to-float(r.a), d.ref.wls.values.at(0))
#close(zcalc.to-uncertainty(r.a), d.ref.wls.errors.at(0), rtol: 1e-5)
#close(zcalc.to-float(r.b), d.ref.wls.values.at(1))

// statistics are zero numbers holding the exact value
#close(zcalc.to-float(r.r-squared), d.ref.wls.r-squared)
#close(zcalc.to-float(r.reduced-chi-squared), d.ref.wls.reduced-chi-squared, rtol: 1e-5)

// floats for further use
#assert.eq(r.fit.names, ("a", "b"))
#assert.eq(r.fit.n, 12)
#assert.eq(r.fit.residuals.len(), 12)
#close(r.fit.residuals.first(), d.y.first() - r.fit.values.b)
#assert.eq(r.fit.covariance.len(), 2)
#close(r.fit.covariance.at(0).at(0), r.fit.errors.a * r.fit.errors.a)
#assert.eq(r.fit.covariance.at(0).at(1), r.fit.covariance.at(1).at(0))
#assert(r.fit.covariance.at(0).at(1) < 0, message: "slope and intercept are anti-correlated for x > 0")
#assert.eq(r.fit.x-range, (0.0, 11.0))
#close(map(r, x: 2, float: true).at(1).first(), 2 * r.fit.values.a + r.fit.values.b)

// unweighted fits have no χ²
#let o = regression.linear(d.x, d.y)
#assert.eq(o.chi-squared, none)
#assert.eq(o.reduced-chi-squared, none)
#assert.eq(o.method, "ordinary least squares")

// regression.* and regression.* are the same functions
#assert.eq(regression.power, regression.power)
