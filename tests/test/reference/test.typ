// zfit.test against SciPy 1.15 (ttest_1samp, ttest_ind, ttest_rel, f_oneway, f.ppf) and the
// published critical values of Grubbs's and Dixon's tests.
#import "/src/zero-fit.typ": floats as zf
#import "/src/zero-fit.typ" as zfit
#import "/tests/util.typ": close
#import "/src/lib/zero/src/zero.typ": zi
#import "/src/lib/zero-calc/src/zero-calc.typ" as zcalc

#let a = (0.412, 0.398, 0.425, 0.405, 0.418)
#let b = (0.436, 0.429, 0.452, 0.426, 0.441, 0.447)
#let c = (0.41, 0.43, 0.42, 0.415)

#let check(result, statistic, dof, p, interval) = {
  close(result.statistic, statistic, rtol: 1e-9, what: "statistic")
  if type(dof) == array { assert.eq(result.dof, dof) } else { close(result.dof, dof, rtol: 1e-9, what: "dof") }
  close(result.p, p, rtol: 1e-6, atol: 1e-12, what: "p")
  assert.eq(result.significant, p < 1 - result.level / 100%)
  if interval != none {
    for (bound, expected) in result.interval.zip(interval) {
      if expected == none { assert.eq(bound, none) } else { close(bound, expected, rtol: 1e-7, what: "interval") }
    }
  }
}

#check(zf.test.t(a, b), -4.27595054381428, 8.479894977118969, 0.0023637328623465383, (-0.04126540054538839, -0.012534599454611349))
#check(zf.test.t(a, b, equal-variance: true), -4.295288444188186, 9.0, 0.0020044562921424027, (-0.04106715744971942, -0.012732842550280314))
#check(zf.test.t(a, b.slice(0, 5), paired: true), -14.4531912338454, 4.0, 0.00013321765351989253, (-0.03004089745433814, -0.02035910254566186))
#check(zf.test.t(a, mu: 0.4, alternative: "greater"), 2.4476713996161212, 4.0, 0.03531107662083156, (0.40149675545284896, none))
#check(zf.test.t(a, mu: 0.42, alternative: "less", confidence: 99%), -1.7724517031702667, 4.0, 0.07550361117916907, (none, 0.4293575264830885))
// the interval is for the difference itself, SciPy's for the difference minus mu
#check(zf.test.t(b, a, mu: 0.01), 2.6863778509465086, 8.479894977118969, 0.026261955362742236, (0.01253459945461134, 0.04126540054538838))
#check(zf.test.f(a, b), 1.09347614410905, (4, 5), 0.9003566058084245, (0.14800934677710886, 10.239825439291778))
#check(zf.test.f(a, b, alternative: "greater"), 1.09347614410905, (4, 5), 0.45017830290421224, (0.21060108069630823, none))
#check(zf.test.anova(a, b, c), 10.865377290617465, (2, 12), 0.0020273612232779756, none)
// two groups: F = t² of Student's test
#check(zf.test.anova(a, b), 18.449502818776747, (1, 9), 0.0020044562921423432, none)

// the estimates
#let welch = zf.test.t(a, b)
#close(welch.estimate, 0.4116 - 0.4385, rtol: 1e-9)
#close(welch.means.at(0), 0.4116)
#assert.eq(welch.method, "welch")
#assert.eq(zf.test.t(a).method, "one-sample")
#assert.eq(zf.test.t(a, b, paired: false, equal-variance: true).method, "student")

// quantities: in the unit of the first sample
#let q = zfit.test.t(a.map(zi.cm), b.map(v => zi.m(v / 100)))
#close(zcalc.impl.utility.read-value(q.estimate).float, 0.4116 - 0.4385, rtol: 1e-9)
#close(q.statistic, welch.statistic, rtol: 1e-12)
#let qe = zcalc.impl.utility.read-value(q.estimate)
#close(qe.uncertainty, calc.abs(welch.estimate / welch.statistic), rtol: 1e-9)

// Grubbs: the critical values of the tables (two-sided, 5 %)
#for (n, expected) in ((5, 1.715), (10, 2.290), (20, 2.708), (30, 2.908)) {
  let values = range(n).map(i => calc.sin(i + 1.0))
  close(zf.test.grubbs(values).critical, expected, rtol: 2e-4, what: "Grubbs critical value for n = " + str(n))
}
#let g = zf.test.grubbs((10.1, 10.3, 9.9, 10.2, 10.0, 11.4))
#close(g.statistic, 1.9724156693618151, rtol: 1e-12)
#close(g.critical, 1.8871451177787133, rtol: 1e-8)
#close(g.p, 0.010116896596039666, rtol: 1e-6)
#assert(g.outlier)
#assert.eq((g.suspect, g.index), (11.4, 5))
#assert(not zf.test.grubbs((10.1, 10.3, 9.9, 10.2, 10.0, 10.6)).outlier)
#assert.eq(zf.test.grubbs((10.1, 10.3, 9.9, 10.2, 10.0, 11.4), alternative: "less").suspect, 9.9)

// Dixon's Q
#let d = zf.test.dixon((0.189, 0.167, 0.187, 0.183, 0.186, 0.182))
#close(d.statistic, 0.015 / 0.022, rtol: 1e-9)
#assert.eq((d.critical, d.outlier, d.suspect, d.index), (0.625, true, 0.167, 1))
#assert.eq(zf.test.dixon((0.189, 0.167, 0.187, 0.183, 0.186, 0.182), confidence: 99%).outlier, false)
#assert.eq(zf.test.dixon((1, 2, 3, 10), confidence: 90%).critical, 0.765)

// rsd and iqr
#let l = (12.1, 12.4, 11.9, 12.2, 12.4)
#close(zf.rsd(l), 1.7387871668521668, rtol: 1e-12)
#close(zf.iqr(l), 0.3, rtol: 1e-12)
#close(zf.iqr(l.map(zi.cm), unit: zi.m), 0.003, rtol: 1e-12)
