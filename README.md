# Zero-Fit
[![Typst Universe](https://img.shields.io/badge/typst%20universe-v0.7.2-239DAD?logo=typst)](https://typst.app/universe/package/zero-fit)
[![Tests](https://github.com/Ants-Aare/zero-fit/actions/workflows/run_tests.yml/badge.svg)](https://github.com/Ants-Aare/zero-fit/actions/workflows/run_tests.yml)
[![Manual](https://img.shields.io/badge/docs-manual.pdf-orange)](https://github.com/Ants-Aare/zero-fit/blob/0.7.2/docs/manual.pdf)
[![MIT License](https://img.shields.io/badge/license-MIT-blue)](https://github.com/Ants-Aare/zero-fit/blob/main/LICENSE)

Regressions and statistics for [Zero](https://typst.app/universe/package/zero) quantities, [Zero-Calc](https://typst.app/universe/package/zero-calc) results and plain numbers, with uncertainties and units.

## Quick start
A regression takes x and y values, optionally uncertainties and units, and returns the fitted parameters.

```typst
#import "@preview/zero:0.7.2": *
#import "@preview/zero-calc:0.7.2" as zcalc
#import "@preview/zero-fit:0.7.2" as zfit
#import "@preview/lilaq:0.6.0" as lq

#let t = (0, 10, 20, 30, 40, 50, 60)
#let absorbance = ("1.00+-0.02", "0.62+-0.02", "0.37+-0.02", "0.23+-0.02", "0.14+-0.02", "0.09+-0.02", "0.05+-0.02")
#let reg = zfit.regression.exponential(t, absorbance, x-unit: zi.s)

#zfit.display.equation(reg)

#lq.diagram(width: 10cm, ..zfit.display.plot(reg))

#zcalc.div(-calc.ln(2), reg.b)
```
<img alt="The fitted equation y = 1.002 e^(−0.0491 s⁻¹ x) with R² = 0.9999, a diagram of the measured points with error bars and the fitted exponential curve, and the half-life (14.13 ± 0.48) s." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/1.png" />

## Models
You can use common function types such as `linear`, `quadratic`, `polynomial`, `exponential`, `logarithmic`, `power`, and others; or use `regression.custom($your math$, x, y)` to define your own custom function. The built-in models estimate their start values from the shape of the data, so they rarely need a `guess`. The values can be floats, strings like `"1.2+-0.1"` or zero quantities; `xerr`, `yerr`, `x-unit` and `y-unit` add uncertainties and units. The fitting runs in a wasm plugin using the [levenberg-marquardt](https://crates.io/crates/levenberg-marquardt) crate.

### Fixed parameters and bounds
`fix` holds parameters at a value instead of fitting them, e.g. `fix: (b: 0)` for a line through the origin, and `bounds` keeps them in a range, e.g. `(k: (0, none))` for $k >= 0$. Fixed parameters have no uncertainty and are marked in the table:

```typst
#let doses = (0.01, 0.03, 0.1, 0.3, 1, 3, 10, 30, 100)
#let response = (6.1, 7.6, 13.2, 26.1, 51.1, 72.5, 87.8, 90.3, 93.4)
#let free = zfit.regression.dose-response(
  doses,
  response,
  x-unit: "µmol L^-1"
)
#let constrained = zfit.regression.dose-response(
  doses,
  response,
  x-unit: "µmol L^-1",
  fix: (bottom: 0, top: 100),
  bounds: (hill: (0, none)),
)

#zfit.display.table(constrained)

#lq.diagram(
  width: 10cm,
  height: 6cm,
  xscale: "log",
  xlabel: [dose [µmol/L]],
  ylabel: [response [%]],
  legend: (position: top + left),
  ..zfit.display.plot(free, label: [free parameters]),
  ..zfit.display.plot(constrained, label: [Bottom = 0, Top = 100], show-data: false),
)
```
<img alt="A table of a dose-response curve with Bottom and Top marked as fixed at 0 and 100, and a diagram with a logarithmic dose axis showing the free fit and the fit with fixed plateaus." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/2.png" />

### Known parameters
`regression.known.<your-function>(...)` makes regressions from known values (usually fitted with another program). They work the same as native zero-fit regressions.

```typst
#let other = zfit.regression.known.linear(
  a: "-0.251+-0.01",
  b: "0.00419+-0.000452",
  x-unit: "mol L^-1",
  domain: (0, 1),
)

#zfit.display.equation(other) \
#let (c, _) = zfit.map(other, y: -0.1)
$A = -0.1 => c = #c.first()$
```
<img alt="The line y = −0.251 L mol⁻¹ x + 4.19 × 10⁻³ from known parameters, the concentration (0.415 ± 0.017) mol/L read off it for A = −0.1, and the line drawn from 0 to 1." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/24.png" />

## Display
### Equation
`zfit.display.equation` writes the model with the fitted values filled in. Pass any [zero](https://typst.app/universe/package/zero) options to format the parameters:

```typst
#zfit.display.equation(reg) \
#zfit.display.equation(reg, x: $t$, y: $A(t)$, r-squared: false) \
#zfit.display.equation(reg, show-error: true, show-units: false, r-squared: false) \
```
<img alt="The equation of the regression three times: as is, with t and A(t) as symbols and without R², and with the uncertainties of the parameters but without units." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/3.png" />

### Table
`zfit.display.table` lists and formats the parameters with uncertainties and units, R², the reduced χ² of weighted fits and the method. Some rows can be omitted. Results of `zfit.summary` can be shown as a table too.

```typst
#zfit.display.table(
  reg,
  omit-dof: false,
)
```
<img alt="A table headed y = a e^(bx) with the rows a, b, R², χ²/ν, degrees of freedom and method." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/4.png" />

### Plot
`zfit.display.plot` returns the data with error bars and the fitted line as [lilaq](https://typst.app/universe/package/lilaq) plots, to spread into `lq.diagram` using the `..` syntax . You can display multiple regressions in one diagram. The legend shows the equation unless `label` is given, further arguments such as `color` go to both plots (`data:` and `line:` to one of them), and `info-table` places the table of results inside the diagram. `show-data: false` and `show-excluded: false` leave out the data points or the excluded points:

```typst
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
```
<img alt="The measured absorbance over time with error bars and the fitted curve, extending slightly beyond the data, the legend with the equation at the bottom left and the table of results at the top right." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/5.png" />

### Confidence intervals and bands
The uncertainties of the fitted parameters are standard uncertainties, which is what further calculations need. For a report, `confidence` shows them as a confidence interval instead: a level like `95%` uses Student's t with the degrees of freedom of the fit, as R and GraphPad Prism do. `(level: 95%, distribution: "normal")`, a coverage factor `(k: 2)` and `(sigma: 3)` work too. `zfit.display.table`, `zfit.display.equation`, `zfit.map`, `zfit.average`, `zfit.weighted-average` and `zfit.summary` take it.

`band` in `zfit.display.plot` draws a confidence band, where the true curve lies, and a prediction band, where a new measurement would fall. The prediction band uses the uncertainties of the data, or the scatter of the residuals for a fit without uncertainties. A dictionary like `(kind: "prediction", confidence: 99%, fill: red.transparentize(80%))` sets the level and the look:

```typst
#let concentration = (0, 0.2, 0.4, 0.6, 0.8, 1.0)
#let signal = (0.012, 0.135, 0.296, 0.418, 0.585, 0.701)
#let cal = zfit.regression.linear(concentration, signal, x-unit: "mol L^-1")

#zfit.display.table(
  cal,
  confidence: 95%,
)
#zfit.display.table(
  cal,
  confidence: (sigma:3),
)

#zfit.display.equation(
  cal,
  confidence: (k: 2)
)

#lq.diagram(
  ..zfit.display.plot(cal, band: ("confidence", "prediction")),
)

#lq.diagram(
  ..zfit.display.plot(cal, band: "prediction"),
)
```
<img alt="A table of a calibration line with the 95 % confidence intervals of slope and intercept and a row naming the interval, the equation with uncertainties at k = 2, and a diagram of the line with a darker confidence band and a lighter, wider prediction band." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/6.png" />

## Excluding points
`exclude` leaves points out of the fit. It takes individual x values (`exclude: (0, 5)`), ranges (`(from: 50)`, `(to: 10)`, `(from: 20, to: 30)`), a condition on x (`x => x > 50`) or an array of these. `zfit.display.plot` draws by default the excluded points in a slightly lighter shade, and the fitted curve across all points:

```typst
#let plateaued-data = ("0.05+-0.01", "0.31+-0.15", "0.11+-0.02", "0.19+-0.02", "0.37+-0.02", "0.42+-0.02", "0.45+-0.04")
#let decay = zfit.regression.exponential(t, plateaued-data, x-unit: zi.s, exclude: ((from: 45), 10))
#lq.diagram(
  width: 10cm,
  height: 6cm,
  xlabel: [$t$ [s]],
  ylabel: [$A$],
  legend: (position: top + left),
  ..zfit.display.plot(decay, excluded:(color:red)),
)
```
<img alt="A signal rising to a plateau: the points up to 40 s are fitted with an exponential, the outlier at 10 s and the plateau from 50 s on are drawn in a lighter shade and are not part of the fit. The curve spans the whole data range." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/7.png" />

## Evaluating a regression
### y at a given x
`zfit.map(reg, x: ...)` evaluates the fit at one or several x values, as floats or quantities, which are converted to the unit of the regression. It returns the x and y values as two matching arrays of zero-calc quantities. The uncertainty of y comes from the uncertainties of the fitted parameters and of x:

```typst
#let (x, y) = zfit.map(reg, x: 25)
$A(25 "s") = #y.first()$

#let (xs, ys) = zfit.map(reg, x: (0, 25, 90))
#ys.join(linebreak())
```
<img alt="A(25 s) = 0.294 ± 0.010, and below the values 1.002 ± 0.019, 0.294 ± 0.010 and 0.0121 ± 0.0017 at 0 s, 25 s and 90 s, one per line." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/8.png" />

### x at a given y
`zfit.map(reg, y: ...)` solves for x, e.g. to read a concentration off a calibration line. Where there is no solution the result is `nan`. `float: true` returns plain floats instead of quantities, e.g. to plot the fit yourself with `lq.plot(..zfit.map(reg, float: true))`:

```typst
#let (half, _) = zfit.map(reg, y: 0.5)
$A = 0.5$ after #half.first()

#let (xs, ys) = zfit.map(reg, y: (0.5, 1, 1.5, 2), float: true)
$y(0.5)$ as a float: #calc.round(xs.first(), digits: 3)
```
<img alt="A = 0.5 after (14.17 ± 0.43) s, and 14.17 as a plain float." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/9.png" />

### Derivatives
`zfit.derive` differentiates a regression and returns the derivative as a regression object, which works the same with `display`, `map` and `derive`. A polynomial becomes a polynomial of one degree less, an exponential and a power law stay one, with new parameters whose uncertainties and covariance come from the fit. Other models, including custom ones, keep their parameters and get the simplified derivative as equation. The unit of y becomes y per x:

```typst
#let parabola = zfit.regression.polynomial(
  (0., 0.1, 0.2, 0.5, 1.0, 2.0),
  (1.9, 3.4, 4.7, 7.7, 10.8, 10.3),
  y-unit: "m",
  x-unit: "s",
  degree: 2,
)
#let linear = zfit.derive(parabola)
#let constant = zfit.derive(parabola, order:2)

#lq.diagram(
  ..zfit.display.plot(parabola, label: [Height], band: "confidence"),
  ..zfit.display.plot(linear, label: [Velocity], band: "confidence"),
  ..zfit.display.plot(constant, label: [Acceleration], band: "confidence"),
)
```
<img alt="The derivatives of the height over time." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/10.png" />

### Integrals
`zfit.integrate` gives the area under a fitted curve, in the unit of y times x. Its uncertainty comes from the full covariance of the parameters, and from the bounds if they have one. With measured points instead of a regression, it uses the trapezoidal rule with the uncertainties of the values:

```typst
#zfit.integrate(reg, from: 0, to: 60) \
#zfit.integrate(reg, from: 0, to: "60+-1", confidence: 95%) \
#zfit.integrate(t, absorbance, x-unit: zi.s)
```
<img alt="The area under the fitted absorbance curve from 0 to 60 s, (19.35 ± 0.47) s, the same with an uncertain end and a 95 % confidence interval, (19.3 ± 1.2) s, and the trapezoidal area under the measured points, (19.75 ± 0.47) s." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/25.png" />

## Plain numbers
Regressions, `zfit.map` and the statistics return zero-calc quantities, which carry uncertainties and units into further calculations with `zcalc`. Pass `float: true` to any of them for plain floats(using the same units). To exclusively use the floats API everywhere, do this instead of importing as usual

```typst
#import "@preview/zero-fit:0.7.2": floats as zfit
#let reg = zfit.regression.exponential(t, absorbance, x-unit: zi.s)
#let (_, ys) = zfit.map(reg, x: 25)
$b = #reg.b$ \
$A(25 "s") = #ys.first()$ \
mean: #zfit.average((14.1, 13.8, 14.5, 14.0, 14.3))
```
<img alt="b = −0.049, A(25 s) = 0.293 and the mean 14.14, all as plain floats with a lot of digits." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/26.png" />

## Statistics
The statistics take the same kinds of values as the regressions and return zero-calc quantities, or plain floats with `float: true`. Spreads (standard deviation, standard error, variance, covariance) are shown with 2 significant figures like an uncertainty, positions (median, mode, percentiles) to the last digit of the mean. `round: (...)` changes the rounding of any of them. The examples use five repeated measurements of the half-life.

### Summary
`zfit.summary` calculates everything at once and returns a dictionary with `n`, `average`, `median`, `mode`, `min`, `max`, `variance`, `std`, `standard-error`, `percentile-25`, `percentile-75` and `percentile-95`.
`zfit.display.table` shows it as a table, without the mode when no value repeats. Remove entries from the dictionary to leave rows out:

```typst
#let half-lives = (14.1, 13.8, 14.5, 14.0, 14.3).map(zi.s)
#let s = zfit.summary(half-lives)

#s.average

#zfit.display.table(s)
```
<img alt="The mean (14.14 ± 0.12) s, and below a table of the statistics: number of values, mean, median, minimum, maximum, variance, standard deviation, standard error and the 25th, 75th and 95th percentiles." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/11.png" />

### Average
`zfit.average` is the mean with its standard error s / √n as uncertainty:

```typst
#zfit.average(half-lives) \
#zfit.average(half-lives, unit: zi.ms) \
#zfit.average(half-lives, confidence: 95%)
```
<img alt="The mean (14.14 ± 0.12) s, the same in milliseconds, and with its 95 % confidence interval (14.14 ± 0.34) s" src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/12.png" />

### Weighted average
`zfit.weighted-average` combines measurements of the same quantity with different uncertainties, weighted with 1/σ². Here two measured half-lives and the one from the regression above:

```typst
#zfit.weighted-average((zi.s("14.1+-0.4"), zi.s("13.8+-0.2"), zcalc.div(-calc.ln(2), reg.b)))
```
<img alt="The weighted average (13.89 ± 0.17) s." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/13.png" />

### Median
`zfit.median` is the middle value, or the mean of the two middle values:

```typst
#zfit.median(half-lives)
```
<img alt="The median 14.10 s." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/14.png" />

### Mode
`zfit.mode` returns the most frequent values as an array, all of them if several are equally frequent, and `none` when no value repeats:

```typst
#zfit.mode((14.1, 13.8, 14.1, 14.0, 13.8).map(zi.s)).join(", ")
```
<img alt="The modes 14.100 s and 13.800 s, to the last digit of their mean (13.960 ± 0.068) s." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/15.png" />

### Standard deviation
`zfit.std` is the sample standard deviation:

```typst
#zfit.std(half-lives)
```
<img alt="The standard deviation 0.27 s." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/16.png" />

### Variance
`zfit.variance` is the sample variance, in the squared unit:

```typst
#zfit.variance(half-lives)
```
<img alt="The variance 0.073 s²." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/17.png" />

### Standard error
`zfit.standard-error` is the standard error of the mean, the uncertainty of `zfit.average`:

```typst
#zfit.standard-error(half-lives)
```
<img alt="The standard error 0.12 s." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/18.png" />

### Relative standard deviation and interquartile range
`zfit.rsd` is the standard deviation relative to the mean in percent, `zfit.iqr` the range between the 25th and 75th percentile, a spread that ignores outliers:

```typst
#zfit.rsd(half-lives) \
#zfit.iqr(half-lives)
```
<img alt="The relative standard deviation 1.9 % and the interquartile range 0.30 s." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/21.png" />

### Percentile
`zfit.percentile` interpolates linearly between the closest ranks, like numpy. The percentile is a ratio or a number between 0 and 1:

```typst
#zfit.percentile(half-lives, 25%) \
#zfit.percentile(half-lives, 0.95)
```
<img alt="The 25th percentile 14.00 s and the 95th percentile 14.46 s." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/19.png" />

### Covariance and correlation
`zfit.covariance` of two arrays has the unit of x times y, `zfit.correlation` is the Pearson coefficient r (for a linear regression R² = r²).

```typst
#zfit.covariance(t.map(zi.s), absorbance) \
#zfit.correlation(t, absorbance)
```
<img alt="The covariance −6.9 s and the correlation −0.9275." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/20.png" />

## Statistical tests
`zfit.test` compares means with Student's t (`t`: one sample against `mu`, two samples with Welch's test or `equal-variance: true`, `paired: true`), variances with `f` and the means of several groups with a one-way `anova`. Each returns a dictionary with the `statistic`, the degrees of freedom `dof`, the p-value `p` and whether it is `significant`; the t-test also its `estimate` and the confidence `interval`. `alternative: "less"` or `"greater"` makes a test one-sided, `confidence: 99%` sets the level. `zfit.display.test` reports a test inline, `zfit.display.table` in full:

```typst
#let warm = (13.2, 13.6, 13.1, 13.9, 13.4).map(zi.s)
#let welch = zfit.test.t(half-lives, warm)
#zfit.display.test(welch) \
difference: #welch.estimate, significant: #welch.significant \
#zfit.display.test(zfit.test.anova(half-lives, warm, (12.6, 12.9, 12.4, 13.0, 12.7).map(zi.s)))

#zfit.display.table(welch)
```
<img alt="Welch’s t-test inline, t(7.77) = 3.73, p = 0.006, the difference (0.70 ± 0.19) s as significant, an ANOVA of three groups F(2, 12) = 32.45, p < 0.001, and a table of the t-test with both means, the difference, its 95 % confidence interval, the alternative hypothesis, t, the degrees of freedom, p and the result." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/22.png" />

### Outliers
`zfit.test.grubbs` tests whether the value farthest from the mean is an outlier, `zfit.test.dixon` the same for 3 to 10 values with Dixon's Q. Both return the `suspect` value, its `index` and whether it is an `outlier`:

```typst
#let replicates = (0.412, 0.398, 0.425, 0.405, 0.418, 0.512)
#let grubbs = zfit.test.grubbs(replicates)
#zfit.display.test(grubbs) \
#zfit.display.test(zfit.test.dixon(replicates)) \
#grubbs.suspect is an outlier: #grubbs.outlier
```
<img alt="Grubbs’s test G = 1.99 above the critical 1.89 with p = 0.006, Dixon’s Q = 0.76 above 0.63, and the line saying that 0.512 is an outlier." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.2/tests/readme/ref/23.png" />

## Documentation
Every function is documented with examples or as a [PDF](https://github.com/Ants-Aare/zero-fit/blob/0.7.2/docs/manual.pdf).

```typst
#zfit.help()
```
