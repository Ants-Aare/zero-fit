#import "utility.typ"
#import "models.typ"

#let linspace(start, stop, num) = {
  if num == 1 { return (float(start),) }
  range(num).map(i => start + (stop - start) * i / (num - 1))
}

/// Evaluate a regression: y at given x values, x at given y values, or points along the fitted curve, as two arrays `(xs, ys)`.
///
/// - `zfit.map(reg, x: 2)`: y at the given x value(s)
/// - `zfit.map(reg, y: 0.35)`: x at the given y value(s), e.g. to read a concentration off a calibration line. `nan` where there is no solution; with several, the one nearest the measured point whose y is closest wins.
/// - `zfit.map(reg, float: true)`: `samples` points over the measured x range (or `domain`), e.g. to plot the fit with `lq.plot(..zfit.map(reg, float: true))`
///
/// Values may be floats or quantities, which are converted to the units of the regression. The results are zero-calc quantities in those units. Their uncertainty comes from the uncertainties of the fitted parameters (with their covariances) and of the given values. `float: true` returns plain floats instead.
///
/// ```example
/// #let cal = zfit.regression.linear(
///   (0, 0.25, 0.5, 0.75, 1.0),
///   (0.002, 0.151, 0.297, 0.452, 0.598),
///   yerr: 0.005,
///   x-unit: "mg mL^-1",
/// )
/// #let (c, _) = zfit.map(cal, y: ("0.210+-0.005", 0.35))
/// concentrations at A = 0.21 and 0.35: #c.join(", ") \
/// #let (_, a) = zfit.map(cal, x: 0.6)
/// absorbance at 0.6 mg/mL: #a.first() \
/// #let (_, plain) = zfit.map(cal, x: 0.6, float: true)
/// as a float: #calc.round(plain.first(), digits: 4)
/// ```
///
/// -> array
#let map(
  /// The result of a regression, e.g. from `zfit.regression.linear`. -> dictionary
  regression,
  /// x value(s) to evaluate the model at. -> auto | int | float | str | content | array
  x: auto,
  /// y value(s) to solve the model for. -> auto | int | float | str | content | array
  y: auto,
  /// The x range: where to sample without `x` and `y` (default: the measured range), where to search for solutions with `y` (default: the measured range, extended by half its width on each side). -> auto | array
  domain: auto,
  /// How many points to sample without `x` and `y`. -> int
  samples: 100,
  /// `true` returns plain floats in the units of the regression instead of zero-calc quantities. -> bool
  float: false,
) = {
  utility.assert-regression(regression, "map")
  utility.assert-type(float, bool, "float", expected: "true or false")
  assert(x == auto or y == auto, message: "zero-fit: map takes either `x` or `y`, not both.")
  let fit = regression.fit
  let read(values, unit) = {
    let values = if type(values) == array { values } else { (values,) }
    values.map(v => utility.to-unit(utility.read-value(v), unit))
  }
  let domain = if domain == auto { none } else {
    assert(
      type(domain) == array and domain.len() == 2,
      message: "zero-fit: `domain` must be a pair like (0, 10)",
    )
    read(domain, fit.x-unit).map(d => d.float)
  }
  let f(params, xs) = models.evaluate(fit.plugin-model, params, xs)

  let (xs, ys, x-errors, y-errors) = if y != auto {
    let given = read(y, fit.y-unit)
    let ys = given.map(d => d.float)
    (models.invert(fit.plugin-model, fit.params, ys, fit.data, domain: domain), ys, none, given.map(d => d.uncertainty))
  } else {
    let given = if x != auto { read(x, fit.x-unit) }
    let xs = if x != auto { given.map(d => d.float) } else {
      let (lo, hi) = if domain != none { domain } else { fit.x-range }
      linspace(lo, hi, samples)
    }
    (xs, f(fit.params, xs), if x != auto { given.map(d => d.uncertainty) }, none)
  }
  if float { return (xs, ys) }

  // uncertainty of the fitted curve at each x: J C Jᵀ with J = ∂f/∂p
  let p = fit.params
  let c = fit.covariance
  let curve-variance = if c == none { xs.map(_ => none) } else {
    let jacobian = range(p.len()).map(k => {
      let h = 1e-3 * calc.sqrt(calc.abs(c.at(k).at(k)))
      if h == 0 { return xs.map(_ => 0) }
      let (up, down) = (p, p)
      up.at(k) += h
      down.at(k) -= h
      f(up, xs).zip(f(down, xs)).map(((a, b)) => (a - b) / (2 * h))
    })
    range(xs.len()).map(i => {
      let sum = 0
      for k in range(p.len()) {
        for l in range(p.len()) { sum += jacobian.at(k).at(i) * jacobian.at(l).at(i) * c.at(k).at(l) }
      }
      sum
    })
  }
  let (lo, hi) = fit.x-range
  let width = if hi > lo { hi - lo } else { 1 }
  let slopes = {
    let h = xs.map(v => if utility.is-finite(v) { 1e-6 * calc.max(calc.abs(v), width) } else { 1 })
    let up = f(p, xs.zip(h).map(((v, d)) => v + d))
    let down = f(p, xs.zip(h).map(((v, d)) => v - d))
    range(xs.len()).map(i => (up.at(i) - down.at(i)) / (2 * h.at(i)))
  }
  let combine(..parts) = {
    let parts = parts.pos().filter(v => v != none)
    if parts.len() == 0 { none } else { calc.sqrt(parts.sum()) }
  }
  let given-errors(errors) = if errors == none { xs.map(_ => none) } else { errors }
  let x-in = given-errors(x-errors)
  let y-in = given-errors(y-errors)
  let (x-out, y-out) = if y != auto {
    // x = f⁻¹(y): curve and measurement uncertainty, divided by the slope
    let x-out = range(xs.len()).map(i => {
      let e = combine(curve-variance.at(i), if y-in.at(i) != none { calc.pow(y-in.at(i), 2) })
      if e != none { e / calc.abs(slopes.at(i)) }
    })
    (x-out, y-in)
  } else {
    let y-out = range(xs.len()).map(i => combine(
      curve-variance.at(i),
      if x-in.at(i) != none { calc.pow(slopes.at(i) * x-in.at(i), 2) },
    ))
    (x-in, y-out)
  }
  (
    range(xs.len()).map(i => utility.result-value(xs.at(i), x-out.at(i), fit.x-unit)),
    range(ys.len()).map(i => utility.result-value(ys.at(i), y-out.at(i), fit.y-unit)),
  )
}
