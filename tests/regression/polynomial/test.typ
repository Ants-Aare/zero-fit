#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#set page(width: auto, height: auto, margin: 1pt)

#let d = fixtures.cubic
#let r = regression.polynomial(d.x, d.y, degree: 3)
#matches(r, d.ref.ols)
#assert.eq(r.model, "polynomial")
#assert.eq(r.fit.names, ("a", "b", "c", "d"))
#matches(regression.polynomial(d.x, d.y, degree: 3, yerr: d.yerr), d.ref.wls)
#matches(regression.polynomial(d.x, d.y, degree: 3, xerr: d.xerr, yerr: d.yerr), d.ref.ev)

// degree 1 is the linear regression
#let l = fixtures.linear
#matches(regression.polynomial(l.x, l.y, degree: 1), l.ref.ols)
#assert.eq(regression.polynomial(l.x, l.y, degree: 1).model, "linear")

// a polynomial through exact data is recovered exactly
#let xs = range(-3, 5)
#let p = regression.polynomial(xs, xs.map(x => 2 * calc.pow(x, 4) - x * x + 0.5), degree: 4)
#for (name, expected) in (a: 2, b: 0, c: -1, d: 0, e: 0.5) {
  close(p.fit.values.at(name), expected, atol: 1e-9, what: name)
}
