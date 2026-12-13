# Zero-Fit
[![Typst Universe](https://img.shields.io/badge/typst%20universe-v0.7.1-239DAD?logo=typst)](https://typst.app/universe/package/zero-fit)
[![Tests](https://github.com/Ants-Aare/zero-fit/actions/workflows/run_tests.yml/badge.svg)](https://github.com/Ants-Aare/zero-fit/actions/workflows/run_tests.yml)
[![Manual](https://img.shields.io/badge/docs-manual.pdf-orange)](https://github.com/Ants-Aare/zero-fit/blob/0.7.1/docs/manual.pdf)
[![MIT License](https://img.shields.io/badge/license-MIT-blue)](https://github.com/Ants-Aare/zero-fit/blob/main/LICENSE)

Regressions and statistics for [Zero](https://typst.app/universe/package/zero) quantities, [Zero-Calc](https://typst.app/universe/package/zero-calc) results and plain numbers, with uncertainties and units.

## Quick start
A regression takes x and y values, optionally uncertainties and units, and returns the fitted parameters.

```typst
#import "@preview/zero:0.7.1": *
#import "@preview/zero-calc:0.7.1" as zcalc
#import "@preview/zero-fit:0.7.1" as zfit
#import "@preview/lilaq:0.6.0" as lq

#let t = (0, 10, 20, 30, 40, 50, 60)
#let absorbance = ("1.00+-0.02", "0.62+-0.02", "0.37+-0.02", "0.23+-0.02", "0.14+-0.02", "0.09+-0.02", "0.05+-0.02")
#let reg = zfit.regression.exponential(t, absorbance, x-unit: zi.s)

#zfit.display.equation(reg)

#lq.diagram(width: 10cm, ..zfit.display.plot(reg))

#zcalc.div(-calc.ln(2), reg.b)
```
<img alt="The fitted equation y = 1.002 e^(−0.0491 s⁻¹ x) with R² = 0.9999, a diagram of the measured points with error bars and the fitted exponential curve, and the half-life (14.13 ± 0.48) s." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/1.png" />

## Models
You can use common function types such as `linear`, `quadratic`, `polynomial`, `exponential`, `logarithmic`, `power`, or use `regression.custom($your math$, x, y)` to define your own custom function. The values can be floats, strings like `"1.2+-0.1"` or zero quantities; `xerr`, `yerr`, `x-unit` and `y-unit` add uncertainties and units. The fitting runs in a wasm plugin using the [levenberg-marquardt](https://crates.io/crates/levenberg-marquardt) crate.

## Display
### Equation
`zfit.display.equation` writes the model with the fitted values filled in. Pass any [zero](https://typst.app/universe/package/zero) options to format the parameters:

```typst
#zfit.display.equation(reg) \
#zfit.display.equation(reg, x: $t$, y: $A(t)$, r-squared: false) \
#zfit.display.equation(reg, show-error: true, show-units: false, r-squared: false) \
```
<img alt="The equation of the regression three times: as is, with t and A(t) as symbols and without R², and with the uncertainties of the parameters but without units." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/2.png" />

### Table
`zfit.display.table` lists and formats the parameters with uncertainties and units, R², the reduced χ² of weighted fits and the method. Some rows can be omitted. Results of `zfit.summary` can be shown as a table too.

```typst
#zfit.display.table(
  reg,
  omit-dof: false,
)
```
<img alt="A table headed y = a e^(bx) with the rows a, b, R², χ²/ν, degrees of freedom and method." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/3.png" />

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
<img alt="The measured absorbance over time with error bars and the fitted curve, extending slightly beyond the data, the legend with the equation at the bottom left and the table of results at the top right." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/4.png" />

## Excluding points
`exclude` leaves points out of the fit. It takes x values (`exclude: (0, 5)`), ranges (`(from: 50)`, `(to: 10)`, `(from: 20, to: 30)`), a condition on x (`x => x > 50`) or an array of these. `zfit.display.plot` draws the excluded points in a slightly lighter shade, and the fitted curve across all points:

```typst
#let plateaued-data = ("0.05+-0.01", "0.31+-0.15", "0.11+-0.02", "0.19+-0.02", "0.37+-0.02", "0.42+-0.02", "0.45+-0.04")
#let decay = zfit.regression.exponential(t, plateaued-data, x-unit: zi.s, exclude: ((from: 45), 10))
#lq.diagram(
  width: 10cm,
  height: 6cm,
  xlabel: [$t$ [s]],
  ylabel: [$A$],
  legend: (position: top + left),
  ..zfit.display.plot(decay),
)
```
<img alt="A signal rising to a plateau: the points up to 40 s are fitted with an exponential, the outlier at 10 s and the plateau from 50 s on are drawn in a lighter shade and are not part of the fit. The curve spans the whole data range." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/5.png" />

## Evaluating a regression
### y at a given x
`zfit.map(reg, x: ...)` evaluates the fit at one or several x values, as floats or quantities, which are converted to the unit of the regression. It returns the x and y values as two matching arrays of zero-calc quantities. The uncertainty of y comes from the uncertainties of the fitted parameters and of x:

```typst
#let (x, y) = zfit.map(reg, x: 25)
$A(25 "s") = #y.first()$

#let (xs, ys) = zfit.map(reg, x: (0, 25, 90))
#ys.join(linebreak())
```
<img alt="A(25 s) = 0.294 ± 0.010, and below the values 1.002 ± 0.019, 0.294 ± 0.010 and 0.0121 ± 0.0017 at 0 s, 25 s and 90 s, one per line." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/6.png" />

### x at a given y
`zfit.map(reg, y: ...)` solves for x, e.g. to read a concentration off a calibration line. Where there is no solution the result is `nan`. `float: true` returns plain floats instead of quantities, e.g. to plot the fit yourself with `lq.plot(..zfit.map(reg, float: true))`:

```typst
#let (half, _) = zfit.map(reg, y: 0.5)
$A = 0.5$ after #half.first()

#let (xs, ys) = zfit.map(reg, y: (0.5, 1, 1.5, 2), float: true)
$y(0.5)$ as a float: #calc.round(xs.first(), digits: 3)
```
<img alt="A = 0.5 after (14.17 ± 0.43) s, and 14.17 as a plain float." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/7.png" />

## Plain numbers
Regressions, `zfit.map` and the statistics return zero-calc quantities, which carry uncertainties and units into further calculations with `zcalc`. Pass `float: true` to any of them for plain floats(using the same units). To exclusively use the floats API everywhere, do this instead of importing as usual

```typst
#import "@preview/zero-fit:0.7.1": floats as zfit
#let reg = zfit.regression.exponential(t, absorbance, x-unit: zi.s)
#let (_, ys) = zfit.map(reg, x: 25)
$b = #reg.b$ \
$A(25 "s") = #ys.first()$ \
mean: #zfit.average((14.1, 13.8, 14.5, 14.0, 14.3))
```
<img alt="b = −0.04905117265155183, A(25 s) = 0.29394625025508864 and the mean 14.14, all as plain floats." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/18.png" />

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
<img alt="The mean (14.14 ± 0.12) s, and below a table of the statistics: number of values, mean, median, minimum, maximum, variance, standard deviation, standard error and the 25th, 75th and 95th percentiles." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/8.png" />

### Average
`zfit.average` is the mean with its standard error s / √n as uncertainty:

```typst
#zfit.average(half-lives) \
#zfit.average(half-lives, unit: zi.ms)
```
<img alt="The mean (14.14 ± 0.12) s, and the same converted to milliseconds." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/9.png" />

### Weighted average
`zfit.weighted-average` combines measurements of the same quantity with different uncertainties, weighted with 1/σ². Here two measured half-lives and the one from the regression above:

```typst
#zfit.weighted-average((zi.s("14.1+-0.4"), zi.s("13.8+-0.2"), zcalc.div(-calc.ln(2), reg.b)))
```
<img alt="The weighted average (13.89 ± 0.17) s." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/10.png" />

### Median
`zfit.median` is the middle value, or the mean of the two middle values:

```typst
#zfit.median(half-lives)
```
<img alt="The median 14.10 s." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/11.png" />

### Mode
`zfit.mode` returns the most frequent values as an array, all of them if several are equally frequent:

```typst
#zfit.mode((14.1, 13.8, 14.1, 14.0, 13.8).map(zi.s)).join(", ")
```
<img alt="The modes 14.100 s and 13.800 s, to the last digit of their mean (13.960 ± 0.068) s." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/12.png" />

### Standard deviation
`zfit.std` is the sample standard deviation:

```typst
#zfit.std(half-lives)
```
<img alt="The standard deviation 0.27 s." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/13.png" />

### Variance
`zfit.variance` is the sample variance, in the squared unit:

```typst
#zfit.variance(half-lives)
```
<img alt="The variance 0.073 s²." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/14.png" />

### Standard error
`zfit.standard-error` is the standard error of the mean, the uncertainty of `zfit.average`:

```typst
#zfit.standard-error(half-lives)
```
<img alt="The standard error 0.12 s." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/15.png" />

### Percentile
`zfit.percentile` interpolates linearly between the closest ranks, like numpy. The percentile is a ratio or a number between 0 and 1:

```typst
#zfit.percentile(half-lives, 25%) \
#zfit.percentile(half-lives, 0.95)
```
<img alt="The 25th percentile 14.00 s and the 95th percentile 14.46 s." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/16.png" />

### Covariance and correlation
`zfit.covariance` of two arrays has the unit of x times y, `zfit.correlation` is the Pearson coefficient r (for a linear regression R² = r²).

```typst
#zfit.covariance(t.map(zi.s), absorbance) \
#zfit.correlation(t, absorbance)
```
<img alt="The covariance −6.9 s and the correlation −0.9275." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/17.png" />

## Documentation
Every function is documented with examples or as a [PDF](https://github.com/Ants-Aare/zero-fit/blob/0.7.1/docs/manual.pdf).

```typst
#zfit.help()
```
