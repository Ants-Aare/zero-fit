// The examples of the README, one page each: README.md embeds ref/<page>.png
// below the code of each page, so keep both in sync.
#import "@preview/zero:0.7.1": num, zi
#import "/src/lib/zero-calc/src/zero-calc.typ" as zcalc
#import "/src/zero-fit.typ" as zfit
#import "@preview/lilaq:0.6.0" as lq
#set page(width: auto, height: auto, margin: .5em)

// 1: quick start
#let t = (0, 10, 20, 30, 40, 50, 60)
#let absorbance = ("1.00+-0.02", "0.62+-0.02", "0.37+-0.02", "0.23+-0.02", "0.14+-0.02", "0.09+-0.02", "0.05+-0.02")
#let reg = zfit.regression.exponential(t, absorbance, x-unit: zi.s)

#zfit.display.equation(reg)

#lq.diagram(width: 10cm, ..zfit.display.plot(reg))

#zcalc.div(-calc.ln(2), reg.b)

#pagebreak()
// 2: display.equation
#zfit.display.equation(reg) \
#zfit.display.equation(reg, x: $t$, y: $A(t)$, r-squared: false) \
#zfit.display.equation(reg, show-error: true, show-units: false, r-squared: false) \

#pagebreak()
// 3: display.table
#zfit.display.table(
  reg,
  omit-dof: false,
)

#pagebreak()
// 4: display.table options
#zfit.display.table(
  reg,
  values: (show-error: false),
  r-squared: (round: (precision: 2)),
)

#pagebreak()
// 5: display.plot
#lq.diagram(
  width: 10cm,
  height: 6cm,
  xlabel: [$t$ [s]],
  ylabel: [$A$],
  legend: (position: bottom + left),
  ..zfit.display.plot(
    reg,
    info-table: (position: top + right),
  ),
)

#pagebreak()
// 6: excluding points
#let signal = (1.00, 0.63, 0.41, 0.27, 0.19, 0.15, 0.14, 0.14, 0.13)
#let decay = zfit.regression.exponential(range(0, 90, step: 10), signal, x-unit: zi.s, exclude: (from: 50))
#lq.diagram(
  width: 10cm,
  height: 6cm,
  xlabel: [$t$ [s]],
  ylabel: [$A$],
  ..zfit.display.plot(decay),
)

#pagebreak()
// 7: map with x
#let (_, at-25s) = zfit.map(reg, x: 25)
$A(25 "s") = #num(at-25s.first(), round: (mode: "figures", precision: 3))$

#let (_, ys) = zfit.map(reg, x: (0, 25, 90).map(zi.s))
#ys.map(y => num(y, round: (mode: "places", precision: 3))).join(", ")

#pagebreak()
// 8: map with y
#let (half, _) = zfit.map(reg, y: 0.5)
$A = 0.5$ after #zi.s(half.first(), round: (mode: "figures", precision: 3))

#pagebreak()
// 9: average
#let half-lives = (14.1, 13.8, 14.5, 14.0, 14.3).map(zi.s)
#zfit.average(half-lives) \
#zfit.average(half-lives, unit: zi.ms)

#pagebreak()
// 10: weighted-average
#zfit.weighted-average((zi.s("14.1+-0.4"), zi.s("13.8+-0.2"), zcalc.div(-calc.ln(2), reg.b)))

#pagebreak()
// 11: median
#zfit.median(half-lives)

#pagebreak()
// 12: mode
#zfit.mode((14.1, 13.8, 14.1, 14.0, 13.8).map(zi.s)).join(", ")

#pagebreak()
// 13: std
#zfit.std(half-lives)

#pagebreak()
// 14: variance
#zfit.variance(half-lives)

#pagebreak()
// 15: standard-error
#zfit.standard-error(half-lives)

#pagebreak()
// 16: percentile
#zfit.percentile(half-lives, 25%) \
#zfit.percentile(half-lives, 0.95)

#pagebreak()
// 17: covariance and correlation
#zfit.covariance(t.map(zi.s), absorbance) \
#zfit.correlation(t, absorbance)

#pagebreak()
// 18: summary
#let s = zfit.summary(half-lives)
#s.n values, #s.average, range #s.min – #s.max, std #s.std
