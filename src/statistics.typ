/// Calculate the mean of the values, with its standard error $s slash sqrt(n)$ as uncertainty, or a confidence interval with `confidence: 95%`.
///
/// The uncertainties of the values are not used, see `zfit.weighted-average` for that. A single value has no uncertainty.
///
/// ```example
/// #let l = (12.1, 12.4, 11.9, 12.2, 12.4).map(zi.cm)
/// #zfit.average(l) \
/// #zfit.average(l, unit: zi.mm)
/// ```
///
/// -> content | float
#let average(
  /// The values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2"` or `"1,2"`. Values in different units are converted to the unit of the first one. -> array
  values,
  /// The unit of the result: given to plain numbers, and quantities are converted to it. E.g. `zi.m` or `"mol L^-1"`. -> none | str | function | content
  unit: none,
  /// `true` returns a plain float in the unit of the result instead of a zero-calc quantity. -> bool
  /// Widen the uncertainty to a confidence interval: a level like `95%` (Student's $t$ with $n - 1$ degrees of freedom), `(level: 95%, distribution: "normal")`, a coverage factor `(k: 2)` or `(sigma: 3)`. -> none | ratio | dictionary
  confidence: none,
  float: false,
  /// Options for zero's rounding of the result, merged into the default, e.g. `(mode: "figures", precision: 3)`. -> dictionary
  round: (:),
) = {
  import "confidence.typ" as intervals
  import "utility.typ": assert-type, result-value, mean-with-error, read-values
  assert-type(float, bool, "float", expected: "true or false")
  assert-type(round, dictionary, "round", expected: "a dictionary of zero rounding options")
  let d = read-values(values, unit)
  let (mean, error) = mean-with-error(d.values)
  let error = if error != none and confidence != none { error * intervals.factor(confidence, d.values.len() - 1) } else {
    error
  }
  result-value(mean, error, d.unit, float: float, round: round)
}

/// Calculate the mean weighted with $1 slash sigma^2$, with uncertainty $1 slash sqrt(sum sigma^(-2))$.
///
/// Use this to combine measurements of the same quantity with different uncertainties. The $sigma$ are taken from the values or from `errors`.
///
/// ```example
/// #zfit.weighted-average((zi.m("2.31+-0.05"), zi.m("2.27+-0.02"), zi.m("2.35+-0.10")))
/// ```
///
/// -> content | float
#let weighted-average(
  /// The values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2"` or `"1,2"`. Values in different units are converted to the unit of the first one. -> array
  values,
  /// The uncertainties: an array, or one value for all. `none` takes them from the values. -> none | int | float | array
  errors: none,
  /// The unit of the result: given to plain numbers, and quantities are converted to it. E.g. `zi.m` or `"mol L^-1"`. -> none | str | function | content
  unit: none,
  /// `true` returns a plain float in the unit of the result instead of a zero-calc quantity. -> bool
  /// Widen the uncertainty to a confidence interval: a level like `95%` (Student's $t$ with $n - 1$ degrees of freedom), `(level: 95%, distribution: "normal")`, a coverage factor `(k: 2)` or `(sigma: 3)`. -> none | ratio | dictionary
  confidence: none,
  float: false,
  /// Options for zero's rounding of the result, merged into the default, e.g. `(mode: "figures", precision: 3)`. -> dictionary
  round: (:),
) = {
  import "confidence.typ" as intervals
  import "utility.typ": assert-type, result-value, read-axis
  assert-type(float, bool, "float", expected: "true or false")
  assert-type(round, dictionary, "round", expected: "a dictionary of zero rounding options")
  assert(type(values) == array and values.len() > 0, message: "zero-fit: `values` must be a non-empty array.")
  let d = read-axis(values, errors, unit, "values", err-name: "errors")
  assert(
    d.errors != none,
    message: "zero-fit: weighted-average needs uncertainties, either in the values (e.g. \"1.2+-0.1\") or as `errors`.",
  )
  let w = d.errors.map(e => 1 / (e * e))
  let total = w.sum()
  let m = range(d.values.len()).map(i => w.at(i) * d.values.at(i)).sum() / total
  let error = calc.sqrt(1 / total)
  if confidence != none { error *= intervals.factor(confidence, d.values.len() - 1) }
  result-value(m, error, d.unit, float: float, round: round)
}

/// Calculate the median: the middle value, or the mean of the two middle values.
///
/// Rounded to the last digit of the mean (whose standard error has 2 significant figures), so it matches `zfit.average`; `round` changes that.
///
/// ```example
/// #let l = (12.1, 12.4, 11.9, 12.2, 12.4).map(zi.cm)
/// #zfit.median(l)
/// ```
///
/// -> content | float
#let median(
  /// The values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2"` or `"1,2"`. Values in different units are converted to the unit of the first one. -> array
  values,
  /// The unit of the result: given to plain numbers, and quantities are converted to it. E.g. `zi.m` or `"mol L^-1"`. -> none | str | function | content
  unit: none,
  /// `true` returns a plain float in the unit of the result instead of a zero-calc quantity. -> bool
  float: false,
  /// Options for zero's rounding of the result, merged into the default, e.g. `(mode: "figures", precision: 3)`. -> dictionary
  round: (:),
) = {
  import "utility.typ": assert-type, interpolate-percentile, mean-with-error, position-round, read-values, result-value
  assert-type(float, bool, "float", expected: "true or false")
  assert-type(round, dictionary, "round", expected: "a dictionary of zero rounding options")
  let d = read-values(values, unit)
  let v = interpolate-percentile(d.values.sorted(), 0.5)
  if float { return v }
  result-value(v, none, d.unit, round: position-round(v, mean-with-error(d.values).at(1)) + round)
}

/// Find the most frequent values, as an array (several if they are equally frequent), or `none` when no value repeats.
///
/// Rounded to the last digit of the mean (whose standard error has 2 significant figures), so it matches `zfit.average`; `round` changes that.
///
/// ```example
/// #zfit.mode((3, 1, 4, 1, 5, 9, 2, 6, 5, 3, 5))
/// ```
///
/// -> array | none
#let mode(
  /// The values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2"` or `"1,2"`. Values in different units are converted to the unit of the first one. -> array
  values,
  /// The unit of the result: given to plain numbers, and quantities are converted to it. E.g. `zi.m` or `"mol L^-1"`. -> none | str | function | content
  unit: none,
  /// `true` returns plain floats in the unit of the result instead of zero-calc quantities. -> bool
  float: false,
  /// Options for zero's rounding of the result, merged into the default, e.g. `(mode: "figures", precision: 3)`. -> dictionary
  round: (:),
) = {
  import "utility.typ": assert-type, mean-with-error, modes, position-round, read-values, result-value
  assert-type(float, bool, "float", expected: "true or false")
  assert-type(round, dictionary, "round", expected: "a dictionary of zero rounding options")
  let d = read-values(values, unit)
  let found = modes(d.values)
  if found == none or float { return found }
  let error = mean-with-error(d.values).at(1)
  found.map(v => result-value(v, none, d.unit, round: position-round(v, error) + round))
}

/// Calculate the sample variance $sum (x - overline(x))^2 slash (n - 1)$, in the squared unit.
///
/// Shown with 2 significant figures, like an uncertainty; `round` changes that.
///
/// Needs at least two values.
///
/// ```example
/// #let l = (12.1, 12.4, 11.9, 12.2, 12.4).map(zi.cm)
/// #zfit.variance(l)
/// ```
///
/// -> content | float
#let variance(
  /// The values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2"` or `"1,2"`. Values in different units are converted to the unit of the first one. -> array
  values,
  /// The unit of the result: given to plain numbers, and quantities are converted to it. E.g. `zi.m` or `"mol L^-1"`. -> none | str | function | content
  unit: none,
  /// `true` returns a plain float in the unit of the result instead of a zero-calc quantity. -> bool
  float: false,
  /// Options for zero's rounding of the result, merged into the default, e.g. `(mode: "figures", precision: 3)`. -> dictionary
  round: (:),
) = {
  import "utility.typ": assert-type, assert-at-least, read-values, result-value, sample-variance, spread-round
  import "lib/zero-calc/src/zero-calc.typ": impl.units.pow-unit
  assert-type(float, bool, "float", expected: "true or false")
  assert-type(round, dictionary, "round", expected: "a dictionary of zero rounding options")
  let d = read-values(values, unit)
  assert-at-least(d.values, 2, "variance")
  result-value(sample-variance(d.values), none, pow-unit(d.unit, 2), float: float, round: spread-round + round)
}

/// Calculate the sample standard deviation $sqrt(sum (x - overline(x))^2 slash (n - 1))$.
///
/// Shown with 2 significant figures, like an uncertainty; `round` changes that.
///
/// Needs at least two values.
///
/// ```example
/// #let l = (12.1, 12.4, 11.9, 12.2, 12.4).map(zi.cm)
/// #zfit.std(l)
/// ```
///
/// -> content | float
#let std(
  /// The values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2"` or `"1,2"`. Values in different units are converted to the unit of the first one. -> array
  values,
  /// The unit of the result: given to plain numbers, and quantities are converted to it. E.g. `zi.m` or `"mol L^-1"`. -> none | str | function | content
  unit: none,
  /// `true` returns a plain float in the unit of the result instead of a zero-calc quantity. -> bool
  float: false,
  /// Options for zero's rounding of the result, merged into the default, e.g. `(mode: "figures", precision: 3)`. -> dictionary
  round: (:),
) = {
  import "utility.typ": assert-type, assert-at-least, read-values, result-value, sample-variance, spread-round
  assert-type(float, bool, "float", expected: "true or false")
  assert-type(round, dictionary, "round", expected: "a dictionary of zero rounding options")
  let d = read-values(values, unit)
  assert-at-least(d.values, 2, "std")
  result-value(calc.sqrt(sample-variance(d.values)), none, d.unit, float: float, round: spread-round + round)
}

/// Calculate the standard error of the mean $s slash sqrt(n)$.
///
/// Shown with 2 significant figures, like an uncertainty; `round` changes that.
///
/// The same value as the uncertainty of `zfit.average`. Needs at least two values.
///
/// ```example
/// #let l = (12.1, 12.4, 11.9, 12.2, 12.4).map(zi.cm)
/// #zfit.standard-error(l)
/// ```
///
/// -> content | float
#let standard-error(
  /// The values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2"` or `"1,2"`. Values in different units are converted to the unit of the first one. -> array
  values,
  /// The unit of the result: given to plain numbers, and quantities are converted to it. E.g. `zi.m` or `"mol L^-1"`. -> none | str | function | content
  unit: none,
  /// `true` returns a plain float in the unit of the result instead of a zero-calc quantity. -> bool
  float: false,
  /// Options for zero's rounding of the result, merged into the default, e.g. `(mode: "figures", precision: 3)`. -> dictionary
  round: (:),
) = {
  import "utility.typ": assert-type, assert-at-least, read-values, result-value, sample-variance, spread-round
  assert-type(float, bool, "float", expected: "true or false")
  assert-type(round, dictionary, "round", expected: "a dictionary of zero rounding options")
  let d = read-values(values, unit)
  assert-at-least(d.values, 2, "standard-error")
  result-value(calc.sqrt(sample-variance(d.values) / d.values.len()), none, d.unit, float: float, round: spread-round + round)
}

/// Calculate the relative standard deviation (coefficient of variation) of the values in percent: $s slash overline(x) dot 100 %$.
///
/// Shown with 2 significant figures, like an uncertainty; `round` changes that. With `float: true` the plain number of percent. Needs at least two values and a mean other than zero.
///
/// ```example
/// #let l = (12.1, 12.4, 11.9, 12.2, 12.4).map(zi.cm)
/// #zfit.rsd(l) \
/// #zfit.rsd(l, float: true)
/// ```
///
/// -> content | float
#let rsd(
  /// The values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2"` or `"1,2"`. Values in different units are converted to the unit of the first one. -> array
  values,
  /// `true` returns the plain number of percent instead of a zero-calc quantity. -> bool
  float: false,
  /// Options for zero's rounding of the result, merged into the default, e.g. `(mode: "figures", precision: 3)`. -> dictionary
  round: (:),
) = {
  import "utility.typ": (
    assert-type, assert-at-least, float-average, read-values, resolve-unit, result-value, sample-variance, spread-round,
  )
  assert-type(float, bool, "float", expected: "true or false")
  assert-type(round, dictionary, "round", expected: "a dictionary of zero rounding options")
  let d = read-values(values, none)
  assert-at-least(d.values, 2, "rsd")
  let mean = float-average(d.values)
  assert(mean != 0, message: "zero-fit: the mean of the values is zero, so their relative standard deviation is not defined.")
  let percent = calc.sqrt(sample-variance(d.values)) / calc.abs(mean) * 100
  result-value(percent, none, resolve-unit("%"), float: float, round: spread-round + round)
}

/// Calculate a percentile of the values, with linear interpolation between the closest ranks.
///
/// Rounded to the last digit of the mean (whose standard error has 2 significant figures), so it matches `zfit.average`; `round` changes that.
///
/// The same convention as numpy's default: the position is $p (n - 1)$ in the sorted values.
///
/// ```example
/// #let l = (12.1, 12.4, 11.9, 12.2, 12.4).map(zi.cm)
/// #zfit.percentile(l, 25%) \
/// #zfit.percentile(l, 0.95)
/// ```
///
/// -> content | float
#let percentile(
  /// The values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2"` or `"1,2"`. Values in different units are converted to the unit of the first one. -> array
  values,
  /// The percentile, as a ratio like `95%` or a number between 0 and 1. -> ratio | int | float
  p,
  /// The unit of the result: given to plain numbers, and quantities are converted to it. E.g. `zi.m` or `"mol L^-1"`. -> none | str | function | content
  unit: none,
  /// `true` returns a plain float in the unit of the result instead of a zero-calc quantity. -> bool
  float: false,
  /// Options for zero's rounding of the result, merged into the default, e.g. `(mode: "figures", precision: 3)`. -> dictionary
  round: (:),
) = {
  import "utility.typ": (
    assert-type, interpolate-percentile, mean-with-error, percentile-fraction, position-round, read-values, result-value,
  )
  assert-type(float, bool, "float", expected: "true or false")
  assert-type(round, dictionary, "round", expected: "a dictionary of zero rounding options")
  let p = percentile-fraction(p)
  let d = read-values(values, unit)
  let v = interpolate-percentile(d.values.sorted(), p)
  if float { return v }
  result-value(v, none, d.unit, round: position-round(v, mean-with-error(d.values).at(1)) + round)
}

/// Calculate the interquartile range of the values: the 75th minus the 25th percentile, a spread that ignores outliers.
///
/// Shown with 2 significant figures, like an uncertainty; `round` changes that. The percentiles are interpolated like `zfit.percentile`.
///
/// ```example
/// #let l = (12.1, 12.4, 11.9, 12.2, 12.4).map(zi.cm)
/// #zfit.iqr(l)
/// ```
///
/// -> content | float
#let iqr(
  /// The values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2"` or `"1,2"`. Values in different units are converted to the unit of the first one. -> array
  values,
  /// The unit of the result: given to plain numbers, and quantities are converted to it. E.g. `zi.m` or `"mol L^-1"`. -> none | str | function | content
  unit: none,
  /// `true` returns a plain float in the unit of the result instead of a zero-calc quantity. -> bool
  float: false,
  /// Options for zero's rounding of the result, merged into the default, e.g. `(mode: "figures", precision: 3)`. -> dictionary
  round: (:),
) = {
  import "utility.typ": assert-type, assert-at-least, interpolate-percentile, read-values, result-value, spread-round
  assert-type(float, bool, "float", expected: "true or false")
  assert-type(round, dictionary, "round", expected: "a dictionary of zero rounding options")
  let d = read-values(values, unit)
  assert-at-least(d.values, 2, "iqr")
  let sorted = d.values.sorted()
  let range = interpolate-percentile(sorted, 0.75) - interpolate-percentile(sorted, 0.25)
  result-value(range, none, d.unit, float: float, round: spread-round + round)
}

/// Calculate the sample covariance $sum (x - overline(x))(y - overline(y)) slash (n - 1)$ of two arrays, in the unit of x times y.
///
/// Shown with 2 significant figures, like an uncertainty; `round` changes that.
///
/// ```example
/// #zfit.covariance((1, 2, 3, 4).map(zi.s), (2.1, 3.9, 6.2, 7.8).map(zi.m))
/// ```
///
/// -> content | float
#let covariance(
  /// The first values, the same kinds as for `zfit.average`. -> array
  x,
  /// The second values, as many as `x`. -> array
  y,
  /// The unit of `x`, like `unit` of `zfit.average`. -> none | str | function | content
  x-unit: none,
  /// The unit of `y`. -> none | str | function | content
  y-unit: none,
  /// `true` returns a plain float in the unit of the result instead of a zero-calc quantity. -> bool
  float: false,
  /// Options for zero's rounding of the result, merged into the default, e.g. `(mode: "figures", precision: 3)`. -> dictionary
  round: (:),
) = {
  import "utility.typ": assert-type, assert-at-least, assert-same-length, centered-sum, read-values, result-value, spread-round
  import "lib/zero-calc/src/zero-calc.typ": impl.units.multiply-unit
  assert-type(float, bool, "float", expected: "true or false")
  assert-type(round, dictionary, "round", expected: "a dictionary of zero rounding options")
  let dx = read-values(x, x-unit, name: "x")
  let dy = read-values(y, y-unit, name: "y")
  assert-same-length(dx.values, dy.values)
  assert-at-least(dx.values, 2, "covariance")
  let c = centered-sum(dx.values, dy.values) / (dx.values.len() - 1)
  result-value(c, none, multiply-unit((dx.unit, dy.unit)), float: float, round: spread-round + round)
}

/// Calculate the Pearson correlation coefficient $r$ of two arrays, between $-1$ and $1$.
///
/// For a linear regression, $R^2 = r^2$.
///
/// ```example
/// #zfit.correlation((1, 2, 3, 4), (2.1, 3.9, 6.2, 7.8))
/// ```
///
/// -> content | float
#let correlation(
  /// The first values, the same kinds as for `zfit.average`. -> array
  x,
  /// The second values, as many as `x`. -> array
  y,
  /// `true` returns a plain float instead of a zero number. -> bool
  float: false,
  /// Options for zero's rounding of the result, merged into the default, e.g. `(mode: "figures", precision: 3)`. -> dictionary
  round: (:),
) = {
  import "utility.typ": assert-type, assert-at-least, assert-same-length, centered-sum, read-values, statistic
  assert-type(float, bool, "float", expected: "true or false")
  assert-type(round, dictionary, "round", expected: "a dictionary of zero rounding options")
  let (x, y) = (read-values(x, none, name: "x").values, read-values(y, none, name: "y").values)
  assert-same-length(x, y)
  assert-at-least(x, 2, "correlation")
  let (sxx, syy) = (centered-sum(x, x), centered-sum(y, y))
  assert(sxx > 0 and syy > 0, message: "zero-fit: the correlation of constant values is undefined.")
  let r = centered-sum(x, y) / calc.sqrt(sxx * syy)
  if float { r } else { statistic(r, round: round) }
}

/// Calculate all statistics of the values at once, as a dictionary.
///
/// The spreads (`variance`, `std`, `standard-error`) are shown with 2 significant figures, the positions (median, mode, minimum, maximum, percentiles) to the last digit of the mean.
///
/// The keys are `n`, `average` (with the standard error), `median`, `mode` (`none` when no value repeats), `min`, `max`, `variance`, `std`, `standard-error`, `percentile-25`, `percentile-75` and `percentile-95`. With a single value, `variance`, `std` and `standard-error` are `none`.
///
/// ```example
/// #let l = (12.1, 12.4, 11.9, 12.2, 12.4).map(zi.cm)
/// #let s = zfit.summary(l)
/// #s.average, #s.min – #s.max
/// ```
///
/// -> dictionary
#let summary(
  /// The values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2"` or `"1,2"`. Values in different units are converted to the unit of the first one. -> array
  values,
  /// The unit of the result: given to plain numbers, and quantities are converted to it. E.g. `zi.m` or `"mol L^-1"`. -> none | str | function | content
  unit: none,
  /// `true` gives every entry as a plain float in its unit instead of a zero-calc quantity. -> bool
  /// Widen the uncertainty to a confidence interval: a level like `95%` (Student's $t$ with $n - 1$ degrees of freedom), `(level: 95%, distribution: "normal")`, a coverage factor `(k: 2)` or `(sigma: 3)`. -> none | ratio | dictionary
  confidence: none,
  float: false,
  /// Options for zero's rounding of the result, merged into the default, e.g. `(mode: "figures", precision: 3)`. -> dictionary
  round: (:),
) = {
  import "confidence.typ" as intervals
  import "utility.typ": (
    assert-type, interpolate-percentile, mean-with-error, modes, position-round, read-values, result-value,
    sample-variance, spread-round,
  )
  import "lib/zero-calc/src/zero-calc.typ": impl.units.pow-unit
  assert-type(float, bool, "float", expected: "true or false")
  assert-type(round, dictionary, "round", expected: "a dictionary of zero rounding options")
  let d = read-values(values, unit)
  let n = d.values.len()
  let sorted = d.values.sorted()
  let (mean, error) = mean-with-error(d.values)
  // positions to the last digit of the mean, spreads with 2 significant figures
  let position(v) = if float { v } else { result-value(v, none, d.unit, round: position-round(v, error) + round) }
  let spread(v, unit) = result-value(v, none, unit, float: float, round: spread-round + round)
  let variance = if n >= 2 { sample-variance(d.values) }
  (
    n: n,
    average: result-value(
      mean,
      if error != none and confidence != none { error * intervals.factor(confidence, n - 1) } else { error },
      d.unit,
      float: float,
      round: round,
    ),
    median: position(interpolate-percentile(sorted, 0.5)),
    mode: {
      let found = modes(d.values)
      if found != none { found.map(position) }
    },
    min: position(sorted.first()),
    max: position(sorted.last()),
    variance: if variance != none { spread(variance, pow-unit(d.unit, 2)) },
    std: if variance != none { spread(calc.sqrt(variance), d.unit) },
    standard-error: if variance != none { spread(calc.sqrt(variance / n), d.unit) },
    percentile-25: position(interpolate-percentile(sorted, 0.25)),
    percentile-75: position(interpolate-percentile(sorted, 0.75)),
    percentile-95: position(interpolate-percentile(sorted, 0.95)),
  )
}
