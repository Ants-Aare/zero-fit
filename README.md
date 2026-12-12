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
#import "@preview/zero-fit:0.7.1" as zfit

#let t = (0, 10, 20, 30, 40, 50, 60)
#let absorbance = ("1.00+-0.02", "0.62+-0.02", "0.37+-0.02", "0.23+-0.02", "0.14+-0.02", "0.09+-0.02", "0.05+-0.02")

#let reg = zfit.regression.exponential(t, absorbance, x-unit: zi.s)
```
<img alt="The fitted equation y = 1.002 e^(−0.0491 s⁻¹ x) with R² = 0.9999, a diagram of the measured points with error bars and the fitted exponential curve, and the half-life (14.13 ± 0.48) s." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/1.png" />

## Models
You can use common function types such as `linear`, `quadratic`, `polynomial`, `exponential`, `logarithmic`, `power`, or use `regression.custom($your math$, x, y)` to define your own custom function. The values can be floats, strings like `"1.2+-0.1"` or zero quantities; `xerr`, `yerr`, `x-unit` and `y-unit` add uncertainties and units. The fitting runs in a wasm plugin using the [levenberg-marquardt](https://crates.io/crates/levenberg-marquardt) crate.

## Display
### Equation
`zfit.display.equation` writes the model with the fitted values filled in. Pass any [zero](https://typst.app/universe/package/zero) options to format the parameters:

```typst
#zfit.display.equation(reg)
#zfit.display.equation(reg, x: $t$, y: $A(t)$, r-squared: false)
#zfit.display.equation(reg, show-error: true, show-units: false, r-squared: false)
```
<img alt="The equation of the regression three times: as is, with t and A(t) as symbols and without R², and with the uncertainties of the parameters but without units." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/2.png" />

### Table
`zfit.display.table` lists and formats the parameters with uncertainties and units, R², the reduced χ² of weighted fits and the method. Some rows can be omitted:

```typst
#zfit.display.table(reg, omit-dof: false)
```
<img alt="A table headed y = a e^(bx) with the rows a, b, R², χ²/ν, degrees of freedom and method." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/3.png" />

`values` formats the parameters with the same options as `zfit.display.equation`, `r-squared` formats R² with the options of zero's `num`:

```typst
#zfit.display.table(
  reg,
  values: (show-error: false),
  r-squared: (round: (precision: 2)),
)
```
<img alt="The same table with the parameters 1.002 and −0.0491 s⁻¹ without uncertainties and R² rounded to 1.00." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/4.png" />

### Plot
`zfit.display.plot` returns the data with error bars and the fitted line as [lilaq](https://typst.app/universe/package/lilaq) plots, to spread into `lq.diagram` using the `..` syntax . You can display multiple regressions in one diagram. The legend shows the equation unless `label` is given, further arguments such as `color` go to both plots (`data:` and `line:` to one of them), and `info-table` places the table of results inside the diagram. `show-data: false` and `show-excluded: false` leave out the data points or the excluded points:

```typst
#lq.diagram(
  xlabel: [$t$ [s]],
  ylabel: [$A$],
  ..zfit.display.plot(reg, info-table: (position: top + right)),
)
```
<img alt="The measured absorbance over time with error bars and the fitted curve, the legend with the equation at the bottom left and the table of results at the top right." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/5.png" />

## Excluding points
`exclude` leaves points out of the fit, e.g. where a decay levels off into a plateau. It takes x values (`exclude: (0, 5)`), ranges (`(from: 50)`, `(to: 10)`, `(from: 20, to: 30)`), a condition on x (`x => x > 50`) or an array of these. `zfit.display.plot` draws the excluded points in a lighter shade:

```typst
#let signal = (1.00, 0.63, 0.41, 0.27, 0.19, 0.15, 0.14, 0.14, 0.13)
#let decay = zfit.regression.exponential(range(0, 90, step: 10), signal, x-unit: zi.s, exclude: (from: 50))
#lq.diagram(
  xlabel: [$t$ [s]],
  ylabel: [$A$],
  ..zfit.display.plot(decay),
)
```
<img alt="An exponential decay fitted to the points up to 40 s, drawn in blue with the fitted curve; the points from 50 s on, where the signal levels off, are drawn in light blue and are not part of the fit." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/6.png" />

## Evaluating a regression
### y at a given x
`zfit.map(reg, x: ...)` evaluates the fit at one or several x values, as floats or quantities, which are converted to the unit of the regression. It returns the x and y values as two arrays of matching floats:

```typst
#let (x, y) = zfit.map(reg, x: 25)

#let (xs, ys) = zfit.map(reg, x: (0, 25, 90).map(zi.s))
```
<img alt="A(25 s) = 0.294, and below the values 1.002, 0.294 and 0.012 at 0 s, 25 s and 90 s." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/7.png" />

### x at a given y
`zfit.map(reg, y: ...)` solves for x, e.g. to read a concentration off a calibration line. Where there is no solution the result is `nan`:

```typst
#let (half, _) = zfit.map(reg, y: 0.5)
$A = 0.5$ after #zi.s(half.first(), round: (mode: "figures", precision: 3))
```
<img alt="A = 0.5 after 14.2 s." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/8.png" />

## Statistics
The statistics take the same kinds of values as the regressions. Units are carried through, and values in different units are converted to the unit of the first one or to `unit`. The examples use five repeated measurements of the half-life.

### Average
`zfit.average` is the mean with its standard error s / √n as uncertainty:

```typst
#let half-lives = (14.1, 13.8, 14.5, 14.0, 14.3).map(zi.s)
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
<img alt="The modes 14.10 s and 13.80 s." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/12.png" />

### Standard deviation
`zfit.std` is the sample standard deviation:

```typst
#zfit.std(half-lives)
```
<img alt="The standard deviation 0.2702 s." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/13.png" />

### Variance
`zfit.variance` is the sample variance, in the squared unit:

```typst
#zfit.variance(half-lives)
```
<img alt="The variance 0.07300 s²." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/14.png" />

### Standard error
`zfit.standard-error` is the standard error of the mean, the uncertainty of `zfit.average`:

```typst
#zfit.standard-error(half-lives)
```
<img alt="The standard error 0.1208 s." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/15.png" />

### Percentile
`zfit.percentile` interpolates linearly between the closest ranks, like numpy. The percentile is a ratio or a number between 0 and 1:

```typst
#zfit.percentile(half-lives, 25%) \
#zfit.percentile(half-lives, 0.95)
```
<img alt="The 25th percentile 14.00 s and the 95th percentile 14.46 s." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/16.png" />

### Covariance and correlation
`zfit.covariance` of two arrays has the unit of x times y, `zfit.correlation` is the Pearson coefficient r (for a linear regression R² = r²). Here between time and absorbance from the quick start:

```typst
#zfit.covariance(t.map(zi.s), absorbance) \
#zfit.correlation(t, absorbance)
```
<img alt="The covariance −6.900 s and the correlation −0.9275." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/17.png" />

### Summary
`zfit.summary` calculates everything at once and returns a dictionary with `n`, `average`, `median`, `mode`, `min`, `max`, `variance`, `std`, `standard-error`, `percentile-25`, `percentile-75` and `percentile-95`:

```typst
#let s = zfit.summary(half-lives)
#s.n values, #s.average, range #s.min – #s.max, std #s.std
```
<img alt="5 values, (14.14 ± 0.12) s, range 13.80 s – 14.50 s, std 0.2702 s." src="https://raw.githubusercontent.com/Ants-Aare/zero-fit/0.7.1/tests/readme/ref/18.png" />


## Documentation
Every function is documented with examples, right in your document or as a [PDF](https://github.com/Ants-Aare/zero-fit/blob/0.7.1/docs/manual.pdf).

```typst
#zfit.help()
```
