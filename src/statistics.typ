/// Calculate the mean of the values, with its standard error $s slash sqrt(n)$ as uncertainty.
///
/// The uncertainties of the values are not used, see `zfit.weighted-average` for that. A single value has no uncertainty.
///
/// ```example
/// #let l = (12.1, 12.4, 11.9, 12.2, 12.4).map(zi.cm)
/// #zfit.average(l) \
/// #zfit.average(l, unit: zi.mm)
/// ```
///
/// -> content
#let average(
  /// The values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2"` or `"1,2"`. Values in different units are converted to the unit of the first one. -> array
  values,
  /// The unit of the result: given to plain numbers, and quantities are converted to it. E.g. `zi.m` or `"mol L^-1"`. -> none | str | function | content
  unit: none,
) = {
  import "utility.typ": float-average, parameter-quantity, read-values, sample-variance
  let d = read-values(values, unit)
  let n = d.values.len()
  let m = float-average(d.values)
  let error = if n >= 2 { calc.sqrt(sample-variance(d.values) / n) }
  parameter-quantity(m, error, d.unit)
}

/// Calculate the mean weighted with $1 slash sigma^2$, with uncertainty $1 slash sqrt(sum sigma^(-2))$.
///
/// Use this to combine measurements of the same quantity with different uncertainties. The $sigma$ are taken from the values or from `errors`.
///
/// ```example
/// #zfit.weighted-average((zi.m("2.31+-0.05"), zi.m("2.27+-0.02"), zi.m("2.35+-0.10")))
/// ```
///
/// -> content
#let weighted-average(
  /// The values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2"` or `"1,2"`. Values in different units are converted to the unit of the first one. -> array
  values,
  /// The uncertainties: an array, or one value for all. `none` takes them from the values. -> none | int | float | array
  errors: none,
  /// The unit of the result: given to plain numbers, and quantities are converted to it. E.g. `zi.m` or `"mol L^-1"`. -> none | str | function | content
  unit: none,
) = {
  import "utility.typ": parameter-quantity, read-axis
  assert(type(values) == array and values.len() > 0, message: "zero-fit: `values` must be a non-empty array.")
  let d = read-axis(values, errors, unit, "values", err-name: "errors")
  assert(
    d.errors != none,
    message: "zero-fit: weighted-average needs uncertainties, either in the values (e.g. \"1.2+-0.1\") or as `errors`.",
  )
  let w = d.errors.map(e => 1 / (e * e))
  let total = w.sum()
  let m = range(d.values.len()).map(i => w.at(i) * d.values.at(i)).sum() / total
  parameter-quantity(m, calc.sqrt(1 / total), d.unit)
}

/// Calculate the median: the middle value, or the mean of the two middle values.
///
/// ```example
/// #let l = (12.1, 12.4, 11.9, 12.2, 12.4).map(zi.cm)
/// #zfit.median(l)
/// ```
///
/// -> content
#let median(
  /// The values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2"` or `"1,2"`. Values in different units are converted to the unit of the first one. -> array
  values,
  /// The unit of the result: given to plain numbers, and quantities are converted to it. E.g. `zi.m` or `"mol L^-1"`. -> none | str | function | content
  unit: none,
) = {
  import "utility.typ": interpolate-percentile, parameter-quantity, read-values
  let d = read-values(values, unit)
  parameter-quantity(interpolate-percentile(d.values.sorted(), 0.5), none, d.unit)
}

/// Find the most frequent values, as an array (all values if none repeats).
///
/// ```example
/// #zfit.mode((3, 1, 4, 1, 5, 9, 2, 6, 5, 3, 5))
/// ```
///
/// -> array
#let mode(
  /// The values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2"` or `"1,2"`. Values in different units are converted to the unit of the first one. -> array
  values,
  /// The unit of the result: given to plain numbers, and quantities are converted to it. E.g. `zi.m` or `"mol L^-1"`. -> none | str | function | content
  unit: none,
) = {
  import "utility.typ": parameter-quantity, read-values
  let d = read-values(values, unit)
  let counts = (:)
  for v in d.values { counts.insert(repr(v), counts.at(repr(v), default: 0) + 1) }
  let most = calc.max(..counts.values())
  d.values.dedup().filter(v => counts.at(repr(v)) == most).map(v => parameter-quantity(v, none, d.unit))
}

/// Calculate the sample variance $sum (x - overline(x))^2 slash (n - 1)$, in the squared unit.
///
/// Needs at least two values.
///
/// ```example
/// #let l = (12.1, 12.4, 11.9, 12.2, 12.4).map(zi.cm)
/// #zfit.variance(l)
/// ```
///
/// -> content
#let variance(
  /// The values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2"` or `"1,2"`. Values in different units are converted to the unit of the first one. -> array
  values,
  /// The unit of the result: given to plain numbers, and quantities are converted to it. E.g. `zi.m` or `"mol L^-1"`. -> none | str | function | content
  unit: none,
) = {
  import "utility.typ": assert-at-least, parameter-quantity, read-values, sample-variance, square-unit
  let d = read-values(values, unit)
  assert-at-least(d.values, 2, "variance")
  parameter-quantity(sample-variance(d.values), none, square-unit(d.unit))
}

/// Calculate the sample standard deviation $sqrt(sum (x - overline(x))^2 slash (n - 1))$.
///
/// Needs at least two values.
///
/// ```example
/// #let l = (12.1, 12.4, 11.9, 12.2, 12.4).map(zi.cm)
/// #zfit.std(l)
/// ```
///
/// -> content
#let std(
  /// The values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2"` or `"1,2"`. Values in different units are converted to the unit of the first one. -> array
  values,
  /// The unit of the result: given to plain numbers, and quantities are converted to it. E.g. `zi.m` or `"mol L^-1"`. -> none | str | function | content
  unit: none,
) = {
  import "utility.typ": assert-at-least, parameter-quantity, read-values, sample-variance
  let d = read-values(values, unit)
  assert-at-least(d.values, 2, "std")
  parameter-quantity(calc.sqrt(sample-variance(d.values)), none, d.unit)
}

/// Calculate the standard error of the mean $s slash sqrt(n)$.
///
/// The same value as the uncertainty of `zfit.average`. Needs at least two values.
///
/// ```example
/// #let l = (12.1, 12.4, 11.9, 12.2, 12.4).map(zi.cm)
/// #zfit.standard-error(l)
/// ```
///
/// -> content
#let standard-error(
  /// The values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2"` or `"1,2"`. Values in different units are converted to the unit of the first one. -> array
  values,
  /// The unit of the result: given to plain numbers, and quantities are converted to it. E.g. `zi.m` or `"mol L^-1"`. -> none | str | function | content
  unit: none,
) = {
  import "utility.typ": assert-at-least, parameter-quantity, read-values, sample-variance
  let d = read-values(values, unit)
  assert-at-least(d.values, 2, "standard-error")
  parameter-quantity(calc.sqrt(sample-variance(d.values) / d.values.len()), none, d.unit)
}

/// Calculate a percentile of the values, with linear interpolation between the closest ranks.
///
/// The same convention as numpy's default: the position is $p (n - 1)$ in the sorted values.
///
/// ```example
/// #let l = (12.1, 12.4, 11.9, 12.2, 12.4).map(zi.cm)
/// #zfit.percentile(l, 25%) \
/// #zfit.percentile(l, 0.95)
/// ```
///
/// -> content
#let percentile(
  /// The values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2"` or `"1,2"`. Values in different units are converted to the unit of the first one. -> array
  values,
  /// The percentile, as a ratio like `95%` or a number between 0 and 1. -> ratio | int | float
  p,
  /// The unit of the result: given to plain numbers, and quantities are converted to it. E.g. `zi.m` or `"mol L^-1"`. -> none | str | function | content
  unit: none,
) = {
  import "utility.typ": fraction, interpolate-percentile, parameter-quantity, read-values
  let p = fraction(p)
  let d = read-values(values, unit)
  parameter-quantity(interpolate-percentile(d.values.sorted(), p), none, d.unit)
}

/// Calculate the sample covariance $sum (x - overline(x))(y - overline(y)) slash (n - 1)$ of two arrays, in the unit of x times y.
///
/// ```example
/// #zfit.covariance((1, 2, 3, 4).map(zi.s), (2.1, 3.9, 6.2, 7.8).map(zi.m))
/// ```
///
/// -> content
#let covariance(
  /// The first values, the same kinds as for `zfit.average`. -> array
  x,
  /// The second values, as many as `x`. -> array
  y,
  /// The unit of `x`, like `unit` of `zfit.average`. -> none | str | function | content
  x-unit: none,
  /// The unit of `y`. -> none | str | function | content
  y-unit: none,
) = {
  import "utility.typ": assert-at-least, float-average, parameter-quantity, read-values, zc-units
  let dx = read-values(x, x-unit, name: "x")
  let dy = read-values(y, y-unit, name: "y")
  assert(
    dx.values.len() == dy.values.len(),
    message: "zero-fit: `x` and `y` must have the same length, got "
      + str(dx.values.len())
      + " and "
      + str(dy.values.len()),
  )
  assert-at-least(dx.values, 2, "covariance")
  let (mx, my) = (float-average(dx.values), float-average(dy.values))
  let c = range(dx.values.len()).map(i => (dx.values.at(i) - mx) * (dy.values.at(i) - my)).sum() / (dx.values.len() - 1)
  parameter-quantity(c, none, zc-units.multiply-unit((dx.unit, dy.unit)))
}

/// Calculate the Pearson correlation coefficient $r$ of two arrays, between $-1$ and $1$.
///
/// For a linear regression, $R^2 = r^2$.
///
/// ```example
/// #zfit.correlation((1, 2, 3, 4), (2.1, 3.9, 6.2, 7.8))
/// ```
///
/// -> content
#let correlation(
  /// The first values, the same kinds as for `zfit.average`. -> array
  x,
  /// The second values, as many as `x`. -> array
  y,
) = {
  import "utility.typ": assert-at-least, float-average, read-values, statistic
  let dx = read-values(x, none, name: "x")
  let dy = read-values(y, none, name: "y")
  assert(
    dx.values.len() == dy.values.len(),
    message: "zero-fit: `x` and `y` must have the same length, got "
      + str(dx.values.len())
      + " and "
      + str(dy.values.len()),
  )
  assert-at-least(dx.values, 2, "correlation")
  let (mx, my) = (float-average(dx.values), float-average(dy.values))
  let sxy = range(dx.values.len()).map(i => (dx.values.at(i) - mx) * (dy.values.at(i) - my)).sum()
  let sxx = dx.values.map(v => (v - mx) * (v - mx)).sum()
  let syy = dy.values.map(v => (v - my) * (v - my)).sum()
  assert(sxx > 0 and syy > 0, message: "zero-fit: the correlation of constant values is undefined.")
  statistic(sxy / calc.sqrt(sxx * syy))
}

/// Calculate all statistics of the values at once, as a dictionary.
///
/// The keys are `n`, `average` (with the standard error), `median`, `mode`, `min`, `max`, `variance`, `std`, `standard-error`, `percentile-25`, `percentile-75` and `percentile-95`. With a single value, `variance`, `std` and `standard-error` are `none`.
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
) = {
  import "utility.typ": interpolate-percentile, parameter-quantity, read-values
  let d = read-values(values, unit)
  let sorted = d.values.sorted()
  let q(v) = parameter-quantity(v, none, d.unit)
  let spread = d.values.len() >= 2
  (
    n: d.values.len(),
    average: average(values, unit: unit),
    median: q(interpolate-percentile(sorted, 0.5)),
    mode: mode(values, unit: unit),
    min: q(sorted.first()),
    max: q(sorted.last()),
    variance: if spread { variance(values, unit: unit) },
    std: if spread { std(values, unit: unit) },
    standard-error: if spread { standard-error(values, unit: unit) },
    percentile-25: q(interpolate-percentile(sorted, 0.25)),
    percentile-75: q(interpolate-percentile(sorted, 0.75)),
    percentile-95: q(interpolate-percentile(sorted, 0.95)),
  )
}
