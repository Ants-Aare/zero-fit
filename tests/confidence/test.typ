// `confidence`: Student's t and normal quantiles, the accepted forms, and the widened uncertainties.
#import "/src/zero-fit.typ": *
#import "/src/confidence.typ" as intervals
#import "/tests/util.typ": close
#import "/src/lib/zero/src/zero.typ": zi
#import "/src/lib/zero-calc/src/zero-calc.typ" as zcalc
#set page(width: auto, height: auto, margin: 1pt)

// quantiles against tables (two-sided level, degrees of freedom)
#for (p, dof, t) in (
  (0.975, 1, 12.706204736),
  (0.975, 2, 4.302652730),
  (0.975, 3, 3.182446305),
  (0.975, 10, 2.228138852),
  (0.975, 30, 2.042272456),
  (0.995, 5, 4.032142984),
  (0.95, 20, 1.724718243),
  (0.9995, 1, 636.6192487),
  (0.975, 1e9, 1.959963985),
) {
  close(intervals.t-quantile(p, dof), t, rtol: 1e-7, what: repr((p, dof)))
}
#close(intervals.normal-quantile(0.975), 1.959963985, rtol: 1e-8)
#close(intervals.normal-quantile(0.995), 2.575829304, rtol: 1e-8)
#close(intervals.normal-quantile(0.05), -1.644853627, rtol: 1e-8)
#close(intervals.t-cdf(2.0, 4), 0.94194173824, rtol: 1e-9)

// the accepted forms
#close(intervals.factor(95%, 3), 3.182446305, rtol: 1e-7)
#close(intervals.factor((level: 95%), 3), 3.182446305, rtol: 1e-7)
#close(intervals.factor((level: 95%, distribution: "t"), 3), 3.182446305, rtol: 1e-7)
#close(intervals.factor((level: 95%, distribution: "normal"), 3), 1.959963985, rtol: 1e-8)
#assert.eq(intervals.factor((k: 2), 3), 2.0)
#assert.eq(intervals.factor((sigma: 3), 3), 3.0)
#assert.eq(intervals.factor(none, 3), 1)

// average: t with n − 1 degrees of freedom
#let l = (12.1, 12.4, 11.9, 12.2, 12.4).map(zi.cm)
#let se = zcalc.to-uncertainty(average(l))
#close(zcalc.to-uncertainty(average(l, confidence: 95%)), se * 2.776445105, rtol: 1e-7)
#close(zcalc.to-uncertainty(average(l, confidence: (k: 2))), 2 * se)
#close(zcalc.to-float(average(l, confidence: 95%)), zcalc.to-float(average(l)))
#close(zcalc.to-uncertainty(summary(l, confidence: 95%).average), se * 2.776445105, rtol: 1e-7)
#let w = (zi.m("2.31+-0.05"), zi.m("2.27+-0.02"), zi.m("2.35+-0.10"))
#close(
  zcalc.to-uncertainty(weighted-average(w, confidence: (level: 95%, distribution: "normal"))),
  zcalc.to-uncertainty(weighted-average(w)) * 1.959963985,
  rtol: 1e-7,
)
// a single value has no uncertainty to widen
#assert.eq(zcalc.to-uncertainty(average((3,), confidence: 95%)), none)

// map: the calculated side is widened with the degrees of freedom of the fit
#let r = regression.linear((0, 1, 2, 3, 4).map(zi.s), (0.1, 2.1, 3.9, 6.2, 7.9).map(zi.m))
#let t = intervals.t-quantile(0.975, r.dof)
#close(zcalc.to-uncertainty(map(r, x: 2.5, confidence: 95%).at(1).first()), t * zcalc.to-uncertainty(map(r, x: 2.5).at(1).first()), rtol: 1e-9)
#let (xs, ys) = map(r, y: "5.0+-0.3", confidence: 95%)
#close(zcalc.to-uncertainty(xs.first()), t * zcalc.to-uncertainty(map(r, y: "5.0+-0.3").at(0).first()), rtol: 1e-9)
#close(zcalc.to-uncertainty(ys.first()), 0.3)
