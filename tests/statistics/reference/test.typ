// Descriptive statistics against numpy (sample statistics, ddof = 1).
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#import "/src/lib/zero-calc/src/zero-calc.typ" as zcalc
#set page(width: auto, height: auto, margin: 1pt)

#let f = zcalc.to-float
#let u = zcalc.to-uncertainty

#for d in (fixtures.stats_odd, fixtures.stats_even) {
  let r = d.ref
  close(f(average(d.x)), r.mean, rtol: 1e-12, what: "mean")
  close(u(average(d.x)), r.standard-error, rtol: 1e-12, what: "standard error in mean")
  close(f(impl.statistics.standard-error(d.x)), r.standard-error, rtol: 1e-12, what: "standard-error")
  close(f(median(d.x)), r.median, rtol: 1e-12, what: "median")
  close(f(variance(d.x)), r.variance, rtol: 1e-12, what: "variance")
  close(f(std(d.x)), r.std, rtol: 1e-12, what: "std")
  for (key, expected) in r.percentiles {
    let p = int(key.slice(1)) * 1%
    close(f(percentile(d.x, p)), expected, rtol: 1e-12, atol: 1e-12, what: "percentile " + repr(p))
    // 0.25 and 25% are the same
    close(f(percentile(d.x, p / 100%)), expected, rtol: 1e-12, atol: 1e-12)
  }
  let modes = impl.statistics.mode(d.x)
  assert.eq(if modes != none { modes.map(f) }, r.mode)
}

// mode: the repeated values in the order they first appear; none without repeats
#assert.eq(impl.statistics.mode((1, 2, 2, 3)).map(f), (2.0,))
#assert.eq(impl.statistics.mode((3, 3, 1, 2, 2)).map(f), (3.0, 2.0))
#assert.eq(impl.statistics.mode((3, 1, 2)), none)
#assert.eq(impl.statistics.mode((5,)), none)

// a single value: mean without uncertainty
#assert.eq(f(average((4.2,))), 4.2)
#assert.eq(u(average((4.2,))), none)

// weighted mean with uncertainties in the values or as `errors`
#let e = fixtures.stats_even
#let wm = weighted-average(e.x, errors: e.err)
#close(f(wm), e.ref.weighted-mean, rtol: 1e-12)
#close(u(wm), e.ref.weighted-error, rtol: 1e-12)
#let with-err = range(e.x.len()).map(i => str(e.x.at(i)) + "+-" + str(e.err.at(i)))
#close(f(weighted-average(with-err)), e.ref.weighted-mean, rtol: 1e-12)
// equal uncertainties: the plain mean, with σ/√n
#close(f(weighted-average(e.x, errors: 0.2)), e.ref.mean, rtol: 1e-12)
#close(u(weighted-average(e.x, errors: 0.2)), 0.2 / calc.sqrt(e.x.len()), rtol: 1e-12)

// covariance and correlation
#let p = fixtures.stats_pair
#close(f(impl.statistics.covariance(p.x, p.y)), p.ref.covariance, rtol: 1e-12)
#close(f(impl.statistics.correlation(p.x, p.y)), p.ref.correlation, rtol: 1e-12)
#close(f(impl.statistics.correlation(p.x, p.x)), 1, rtol: 1e-12)
#close(f(impl.statistics.correlation(p.x, p.x.map(v => -2 * v))), -1, rtol: 1e-12)
// covariance of x with itself is its variance
#close(f(impl.statistics.covariance(p.x, p.x)), f(variance(p.x)), rtol: 1e-12)
// r² of a linear regression is the squared correlation
#close(regression.linear(p.x, p.y).fit.r-squared, calc.pow(f(impl.statistics.correlation(p.x, p.y)), 2), rtol: 1e-10)

// summary bundles everything
#let s = impl.statistics.summary(fixtures.stats_odd.x)
#let r = fixtures.stats_odd.ref
#assert.eq(s.n, r.n)
#close(f(s.average), r.mean, rtol: 1e-12)
#close(u(s.average), r.standard-error, rtol: 1e-12)
#close(f(s.min), r.min)
#close(f(s.max), r.max)
#close(f(s.variance), r.variance, rtol: 1e-12)
#close(f(s.std), r.std, rtol: 1e-12)
#close(f(s.standard-error), r.standard-error, rtol: 1e-12)
#close(f(s.percentile-25), r.percentiles.p25, rtol: 1e-12)
#close(f(s.percentile-75), r.percentiles.p75, rtol: 1e-12)
#close(f(s.percentile-95), r.percentiles.p95, rtol: 1e-12)
#assert.eq(if s.mode != none { s.mode.map(f) }, r.mode)
// a single value has no spread
#let one = impl.statistics.summary((3,))
#assert.eq(one.std, none)
#assert.eq(one.variance, none)
