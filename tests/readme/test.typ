// The examples of the README, one page each: README.md embeds ref/<page>.png
// below the code of each page, so keep both in sync.
#import "/src/lib/zero/src/zero.typ": num, set-unit, zi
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
// 2: models, fixed parameters and bounds
#let doses = (0.01, 0.03, 0.1, 0.3, 1, 3, 10, 30, 100)
#let response = (6.1, 7.6, 13.2, 26.1, 51.1, 72.5, 87.8, 90.3, 93.4)
#let free = zfit.regression.dose-response(doses, response, x-unit: "µmol L^-1")
#let constrained = zfit.regression.dose-response(
  doses,
  response,
  x-unit: "µmol L^-1",
  fix: (bottom: 0, top: 100),
  bounds: (hill: (0, none)),
)

#grid(
  columns: 2,
  column-gutter: 1em,
  align: center,
  zfit.display.table(constrained),
  lq.diagram(
    width: 10cm,
    height: 6cm,
    xscale: "log",
    xlabel: [dose [µmol/L]],
    ylabel: [response [%]],
    legend: (position: top + left),
    ..zfit.display.plot(free, label: [all parameters free]),
    ..zfit.display.plot(constrained, label: [Bottom = 0, Top = 100], show-data: false),
  ),
)

#pagebreak()
// 3: display.equation
#zfit.display.equation(reg) \
#zfit.display.equation(reg, x: $t$, y: $A(t)$, r-squared: false) \
#zfit.display.equation(reg, show-error: true, show-units: false, r-squared: false) \

#pagebreak()
// 4: display.table
#zfit.display.table(
  reg,
  omit-dof: false,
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
// 6: confidence intervals and bands
#let concentration = (0, 0.2, 0.4, 0.6, 0.8, 1.0)
#let signal = (0.012, 0.135, 0.296, 0.418, 0.585, 0.701)
#let cal = zfit.regression.linear(concentration, signal, x-unit: "mol L^-1")

#grid(
  columns: 2,
  column-gutter: 1em,
  zfit.display.table(
    cal,
    confidence: 95%,
  ),
  zfit.display.table(
    cal,
    confidence: (sigma: 3),
  ),
)

#zfit.display.equation(cal, confidence: (k: 2))

#lq.diagram(
  width: 6cm,
  height: 4cm,
  legend: (position: top + left),
  xlabel: [$c$ [mol/L]],
  ylabel: [$A$],
  ..zfit.display.plot(cal, band: (kind: "confidence", confidence: 99%), label: [calibration]),
)
#lq.diagram(
  width: 6cm,
  height: 4cm,
  legend: (position: top + left),
  xlabel: [$c$ [mol/L]],
  ylabel: [$A$],
  ..zfit.display.plot(cal, band: "prediction", label: [calibration]),
)

#pagebreak()
// 7: excluding points
#let plateaued-data = ("0.05+-0.01", "0.31+-0.15", "0.11+-0.02", "0.19+-0.02", "0.37+-0.02", "0.42+-0.02", "0.45+-0.04")
#let decay = zfit.regression.exponential(t, plateaued-data, x-unit: zi.s, exclude: ((from: 45), 10))
#lq.diagram(
  width: 10cm,
  height: 6cm,
  xlabel: [$t$ [s]],
  ylabel: [$A$],
  legend: (position: top + left),
  ..zfit.display.plot(decay, excluded: (color: red)),
)

#pagebreak()
// 8: map with x
#let (x, y) = zfit.map(reg, x: 25)
$A(25 "s") = #y.first()$

#let (xs, ys) = zfit.map(reg, x: (0, 25, 90))
#ys.join(linebreak())

#pagebreak()
// 9: map with y
#let (half, _) = zfit.map(reg, y: 0.5)
$A = 0.5$ after #half.first()

#let (xs, ys) = zfit.map(reg, y: (0.5, 1, 1.5, 2), float: true)
$y(0.5)$ as a float: #calc.round(xs.first(), digits: 3)

#pagebreak()
// 10: derivatives
#let parabola = zfit.regression.polynomial(
  (0., 0.1, 0.2, 0.5, 1.0, 2.0),
  (1.9, 3.4, 4.7, 7.7, 10.8, 10.3),
  y-unit: "m",
  x-unit: "s",
  degree: 2,
)
#let linear = zfit.derive(parabola)
#let constant = zfit.derive(parabola, order: 2)

#lq.diagram(
  width: 10cm,
  xlim: (-0.1, 2.1),
  height: 6cm,
  xlabel: [$t$ [s]],
  legend: (position: top + left),
  ..zfit.display.plot(parabola, label: [Height], band: "confidence"),
  ..zfit.display.plot(linear, label: [Velocity], band: "confidence"),
  ..zfit.display.plot(constant, label: [Acceleration], band: "confidence"),
)

#pagebreak()
// 11: summary
#let half-lives = (14.1, 13.8, 14.5, 14.0, 14.3).map(zi.s)
#let s = zfit.summary(half-lives)

#s.average

#zfit.display.table(s)

#pagebreak()
// 12: average
#zfit.average(half-lives) \
#zfit.average(half-lives, unit: zi.ms) \
#zfit.average(half-lives, confidence: 95%)

#pagebreak()
// 13: weighted-average
#zfit.weighted-average((zi.s("14.1+-0.4"), zi.s("13.8+-0.2"), zcalc.div(-calc.ln(2), reg.b)))

#pagebreak()
// 14: median
#zfit.median(half-lives)

#pagebreak()
// 15: mode
#zfit.mode((14.1, 13.8, 14.1, 14.0, 13.8).map(zi.s)).join(", ")

#pagebreak()
// 16: std
#zfit.std(half-lives)

#pagebreak()
// 17: variance
#zfit.variance(half-lives)

#pagebreak()
// 18: standard-error
#zfit.standard-error(half-lives)

#pagebreak()
// 19: percentile
#zfit.percentile(half-lives, 25%) \
#zfit.percentile(half-lives, 0.95)

#pagebreak()
// 20: covariance and correlation
#zfit.covariance(t.map(zi.s), absorbance) \
#zfit.correlation(t, absorbance)

#pagebreak()
// 21: rsd and iqr
#zfit.rsd(half-lives) \
#zfit.iqr(half-lives)

#pagebreak()
// 22: t-test and ANOVA
#let warm = (13.2, 13.6, 13.1, 13.9, 13.4).map(zi.s)
#let welch = zfit.test.t(half-lives, warm)
#zfit.display.test(welch) \
difference: #welch.estimate, significant: #welch.significant \
#zfit.display.test(zfit.test.anova(half-lives, warm, (12.6, 12.9, 12.4, 13.0, 12.7).map(zi.s)))

#zfit.display.table(welch)

#pagebreak()
// 23: outlier tests
#let replicates = (0.412, 0.398, 0.425, 0.405, 0.418, 0.512)
#let grubbs = zfit.test.grubbs(replicates)
#zfit.display.test(grubbs) \
#zfit.display.test(zfit.test.dixon(replicates)) \
#grubbs.suspect is an outlier: #grubbs.outlier

#pagebreak()
// 24: a regression from known parameters
#let other = zfit.regression.known.linear(
  a: "-0.251+-0.01",
  b: "0.00419+-0.000452",
  x-unit: "mol L^-1",
  domain: (0, 1),
)
#zfit.display.equation(other) \
#let (c, _) = zfit.map(other, y: -0.1)
$A = -0.1 => c = #c.first()$

#pagebreak()
// 25: integrals
#zfit.integrate(reg, from: 0, to: 60) \
#zfit.integrate(reg, from: 0, to: "60+-1", confidence: 95%) \
#zfit.integrate(t, absorbance, x-unit: zi.s)

#pagebreak()
// 26: the float API (last, as it replaces `zfit`)
#import "/src/zero-fit.typ": floats as zfit
#let reg = zfit.regression.exponential(t, absorbance, x-unit: zi.s)
#let (_, ys) = zfit.map(reg, x: 25)
$b = #reg.b$ \
$A(25 "s") = #ys.first()$ \
mean: #zfit.average((14.1, 13.8, 14.5, 14.0, 14.3))
