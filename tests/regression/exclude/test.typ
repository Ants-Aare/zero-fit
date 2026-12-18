// `exclude`: points left out of the fit give the same result as fitting without them.
#import "/src/zero-fit.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#set page(width: auto, height: auto, margin: 1pt)

#let x = (0, 1, 2, 3, 4, 5, 6, 7)
#let y = (0.02, 0.21, 0.39, 0.62, 0.79, 0.93, 0.98, 1.01)
#let yerr = (0.02,) * 8
#let fit-of(reg) = reg.fit.params
#let close(a, b) = a.zip(b).all(((p, q)) => calc.abs(p - q) <= 1e-9 * calc.max(1, calc.abs(q)))
#let reference(keep) = fit-of(regression.linear(keep.map(i => x.at(i)), keep.map(i => y.at(i)), yerr: 0.02))

#let first-five = reference(range(5))
#for exclude in (
  (from: 5),
  (from: 4.5, to: 100),
  x => x >= 5,
  (5, 6, 7),
  (5, (from: 6)),
  (5.0, x => x > 5.5),
) {
  let reg = regression.linear(x, y, yerr: yerr, exclude: exclude)
  assert(close(fit-of(reg), first-five), message: repr(exclude))
  assert.eq(reg.fit.n, 5)
  assert.eq(reg.dof, 3)
  assert.eq(reg.fit.excluded.x, (5.0, 6.0, 7.0))
  assert.eq(reg.fit.excluded.y, (0.93, 0.98, 1.01))
  assert.eq(reg.fit.excluded.yerr, (0.02,) * 3)
  assert.eq(reg.fit.excluded.xerr, none)
  assert.eq(reg.fit.x-range, (0.0, 4.0))
}

// ranges are inclusive, open ends with only `from` or `to`
#assert(close(fit-of(regression.linear(x, y, yerr: yerr, exclude: (to: 1))), reference(range(2, 8))))
#assert(close(fit-of(regression.linear(x, y, yerr: yerr, exclude: (from: 2, to: 3))), reference((0, 1, 4, 5, 6, 7))))
#assert(close(fit-of(regression.linear(x, y, yerr: yerr, exclude: 3)), reference((0, 1, 2, 4, 5, 6, 7))))

// nothing excluded
#let all = regression.linear(x, y, yerr: yerr)
#assert.eq(all.fit.excluded.x, ())
#assert(close(fit-of(regression.linear(x, y, yerr: yerr, exclude: ())), fit-of(all)))
#assert(close(fit-of(regression.linear(x, y, yerr: yerr, exclude: x => false)), fit-of(all)))

// quantities are converted to the unit of x
#let t = x.map(zi.s)
#assert.eq(regression.linear(t, y, exclude: (from: zi.ms(5000))).fit.n, 5)
#assert.eq(regression.linear(t, y, exclude: zi.s(3)).fit.n, 7)
#assert.eq(regression.linear(t, y, exclude: "3").fit.n, 7)

// every model takes `exclude`
#let e = (1.0, 0.62, 0.37, 0.23, 0.14, 0.09, 0.08, 0.08)
#assert.eq(regression.exponential(x, e, exclude: (from: 6)).fit.n, 6)
#assert.eq(regression.quadratic(x, y, exclude: 0).fit.n, 7)
#assert.eq(regression.polynomial(x, y, degree: 3, exclude: 0).fit.n, 7)
#assert.eq(regression.logarithmic(x.slice(1), y.slice(1), exclude: 7).fit.n, 6)
#assert.eq(regression.power(x.slice(1), y.slice(1), exclude: 7).fit.n, 6)
#assert.eq(regression.custom($y = a x + b$, x, y, exclude: (from: 5)).fit.n, 5)
#assert.eq(regression.linear(x, y, float: true, exclude: (from: 5)).fit.n, 5)
