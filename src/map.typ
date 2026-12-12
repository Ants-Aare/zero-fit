#import "utility.typ"
#import "models.typ"

/// Evaluate a regression: y at given x values, x at given y values, or points along the fitted curve as `(xs, ys)`.
///
/// - `zfit.map(reg)`: `samples` points over the measured x range (or `domain`), e.g. to plot the fit with `lq.plot(..zfit.map(reg))`
/// - `zfit.map(reg, x: 2)`: y at the given x value(s)
/// - `zfit.map(reg, y: 0.35)`: x at the given y value(s), e.g. to read a concentration off a calibration line. `nan` where there is no solution; with several, the one nearest the measured point whose y is closest wins.
///
/// Values may be floats or quantities, which are converted to the units of the regression. The result is always plain floats in those units.
///
/// ```example
/// #let cal = zfit.regression.linear(
///   (0, 0.25, 0.5, 0.75, 1.0),
///   (0.002, 0.151, 0.297, 0.452, 0.598),
/// )
/// #let (c, _) = zfit.map(cal, y: (0.21, 0.35))
/// x at y = 0.21 and 0.35: #c.map(v => calc.round(v, digits: 3)) \
/// #let (_, a) = zfit.map(cal, x: 0.6)
/// y at x = 0.6: #calc.round(a.first(), digits: 3)
/// ```
///
/// -> array
#let map(
  /// The result of a regression, e.g. from `zfit.regression.linear`. -> dictionary
  regression,
  /// x value(s) to evaluate the model at. -> auto | int | float | content | array
  x: auto,
  /// y value(s) to solve the model for. -> auto | int | float | content | array
  y: auto,
  /// The x range: where to sample without `x` and `y` (default: the measured range), where to search for solutions with `y` (default: the measured range, extended by half its width on each side). -> auto | array
  domain: auto,
  /// How many points to sample without `x` and `y`. -> int
  samples: 100,
) = {
  assert(
    type(regression) == dictionary and "fit" in regression,
    message: "zero-fit: map needs the result of a regression, got " + repr(regression),
  )
  assert(x == auto or y == auto, message: "zero-fit: map takes either `x` or `y`, not both.")
  let fit = regression.fit
  let floats(values, unit) = {
    let values = if type(values) == array { values } else { (values,) }
    values.map(v => utility.to-unit(utility.read-value(v), unit).float)
  }
  let domain = if domain == auto { none } else {
    assert(
      type(domain) == array and domain.len() == 2,
      message: "zero-fit: `domain` must be a pair like (0, 10)",
    )
    floats(domain, fit.x-unit)
  }
  if y != auto {
    let ys = floats(y, fit.y-unit)
    return (models.invert(fit.plugin-model, fit.params, ys, fit.data, domain: domain), ys)
  }
  let xs = if x != auto { floats(x, fit.x-unit) } else {
    let (lo, hi) = if domain != none { domain } else { fit.x-range }
    utility.linspace(lo, hi, samples)
  }
  return (xs, models.evaluate(fit.plugin-model, fit.params, xs))
}
