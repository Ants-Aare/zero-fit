/// Integrate: the area under a fitted curve or under measured points, e.g. the area under the curve (AUC) of a concentration over time, with its uncertainty and the unit of y times x.
///
/// - `zfit.integrate(reg, from: 0, to: 10)`: the integral of the fitted function, computed to about 10 digits (adaptive Gauss–Kronrod quadrature in the plugin). Its uncertainty comes from the full covariance of the parameters, $sigma^2 = g^T C g$ with $g_j = integral (partial f) / (partial p_j) dif x$. Without `from` and `to`, it integrates over the measured x range.
/// - `zfit.integrate(x, y)`: the area under the points with the trapezoidal rule, linear between neighbouring points, like the AUC in pharmacokinetics. Its uncertainty comes from the uncertainties of the values, in y and x.
///
/// Bounds may be quantities or have an uncertainty themselves, e.g. `to: "30+-0.5"`: it adds $f(b) sigma_b$ (and $f(a) sigma_a$). The integral is signed: parts below zero count negative, and `from` above `to` gives the negative area.
///
/// ```example
/// #let t = (0, 0.5, 1, 2, 4, 6, 8, 12)
/// #let c = (0, 4.1, 6.2, 7.0, 5.1, 3.2, 2.0, 0.8)
/// #let reg = zfit.regression.custom(
///   $c(t) = A (e^(-k t) - e^(-k_a t))$,
///   t,
///   c,
///   yerr: 0.3,
///   guess: (A: 10, k: 0.25, k_a: 1.5),
///   x-unit: "h",
///   y-unit: "mg L^-1",
/// )
/// fit: #zfit.integrate(reg, from: 0, to: 12) \
/// points: #zfit.integrate(t, c, yerr: 0.3, x-unit: "h", y-unit: "mg L^-1") \
/// with an uncertain end: #zfit.integrate(reg, from: 0, to: "12+-0.25")
/// ```
///
/// -> content | float
#let integrate(
  /// A regression, e.g. from `zfit.regression.exponential` (also from `zfit.regression.known` or `zfit.derive`), or the x and y values of measured points: arrays of floats, zero numbers or quantities, zero-calc results or strings like `"1.2+-0.1"`. -> dictionary | array
  ..data,
  /// The lower bound, in the unit of x: a float, a string like `"0.5+-0.1"`, a zero quantity or a zero-calc result. `auto`: the smallest measured x. -> auto | int | float | str | content
  from: auto,
  /// The upper bound, like `from`. `auto`: the largest measured x. -> auto | int | float | str | content
  to: auto,
  /// Uncertainties of the x values of measured points: an array, or one value for all. `none` takes them from the values. -> none | int | float | array
  xerr: none,
  /// Uncertainties of the y values of measured points, like `xerr`. -> none | int | float | array
  yerr: none,
  /// The unit of the x values of measured points: given to plain numbers, and quantities are converted to it. -> none | str | function | content
  x-unit: none,
  /// The unit of the y values of measured points, like `x-unit`. -> none | str | function | content
  y-unit: none,
  /// Widen the uncertainty to a confidence interval: a level like `95%` (Student's $t$ with the degrees of freedom of a fit; the normal distribution for points, whose uncertainties are known), `(level: 95%, distribution: "normal")`, a coverage factor `(k: 2)` or `(sigma: 3)`. -> none | ratio | dictionary
  confidence: none,
  /// `true` returns the area as a plain float in the units of x and y. -> bool
  float: false,
) = {
  import "utility.typ"
  import "models.typ"
  import "confidence.typ" as intervals
  import "lib/zero-calc/src/zero-calc.typ": impl.units.multiply-unit
  utility.assert-type(float, bool, "float", expected: "true or false")
  if data.named().len() > 0 {
    assert(false, message: "zero-fit: integrate has no parameter `" + data.named().keys().first() + "`")
  }
  let data = data.pos()
  let is-regression = data.len() == 1 and type(data.first()) == dictionary and "fit" in data.first()
  assert(
    is-regression or data.len() == 2,
    message: "zero-fit: integrate takes a regression, or the x and y values of measured points.",
  )
  // the points, or the fit with its units
  let points = if not is-regression {
    let d = models.read-data(data.at(0), data.at(1), xerr, yerr, x-unit, y-unit)
    assert(d.x.len() >= 2, message: "zero-fit: integrating points needs at least 2 of them, got " + str(d.x.len()))
    let order = range(d.x.len()).sorted(key: i => d.x.at(i))
    let pick(values) = if values == none { none } else { order.map(i => values.at(i)) }
    d + (x: pick(d.x), y: pick(d.y), xerr: pick(d.xerr), yerr: pick(d.yerr))
  }
  if is-regression {
    assert(
      (xerr, yerr, x-unit, y-unit).all(v => v == none),
      message: "zero-fit: `xerr`, `yerr`, `x-unit` and `y-unit` are for measured points; a regression has its own.",
    )
  }
  let fit = if is-regression { data.first().fit }
  let (xu, yu) = if is-regression { (fit.x-unit, fit.y-unit) } else { (points.x-unit, points.y-unit) }
  let span = if is-regression { fit.x-range } else { (points.x.first(), points.x.last()) }
  let bound(value, default) = {
    if value == auto {
      assert(
        default != none,
        message: "zero-fit: a regression without data needs `from` and `to` to integrate.",
      )
      return (float: default, uncertainty: none)
    }
    let v = utility.to-unit(utility.read-value(value), xu)
    (float: v.float, uncertainty: v.uncertainty)
  }
  let (a, b) = if span == none { (bound(from, none), bound(to, none)) } else {
    (bound(from, span.at(0)), bound(to, span.at(1)))
  }

  let (value, variance, dof) = if is-regression {
    let r = cbor(models.fitter.integrate(cbor.encode((
      model: fit.plugin-model,
      params: fit.params,
      from: a.float,
      to: b.float,
    ))))
    let c = fit.covariance
    let n = fit.params.len()
    let parameters = if c == none { 0 } else {
      range(n).map(j => range(n).map(k => r.gradient.at(j) * c.at(j).at(k) * r.gradient.at(k)).sum()).sum()
    }
    let edges = ((r.f-from, a.uncertainty), (r.f-to, b.uncertainty))
      .filter(((f, u)) => u != none and u > 0)
      .map(((f, u)) => {
        assert(f != none, message: "zero-fit: the function is not finite at an uncertain bound of the integral.")
        f * f * u * u
      })
      .sum(default: 0)
    (r.value, parameters + edges, data.first().dof)
  } else {
    // trapezoids between neighbouring points, cut at the bounds: the area is Σ w_i y_i
    let (xs, ys) = (points.x, points.y)
    let n = xs.len()
    let (lo, hi, sign) = if a.float <= b.float { (a.float, b.float, 1) } else { (b.float, a.float, -1) }
    assert(
      lo >= xs.first() - 1e-12 * calc.abs(xs.first()) and hi <= xs.last() + 1e-12 * calc.abs(xs.last()),
      message: "zero-fit: the bounds of the integral must be within the measured x range, from "
        + str(xs.first())
        + " to "
        + str(xs.last()),
    )
    // without bounds, the area runs from the first to the last point and moves with them
    let moves-lo = from == auto and sign == 1 or to == auto and sign == -1
    let moves-hi = to == auto and sign == 1 or from == auto and sign == -1
    let bounds(first, last) = (if moves-lo { first } else { lo }, if moves-hi { last } else { hi })
    // the weights of y_i and y_(i+1) in the trapezoid between x0 and x1, cut at [lo, hi]
    let trapezoid(x0, x1, lo, hi) = {
      let (u, v) = (calc.max(x0, lo), calc.min(x1, hi))
      if x1 > x0 and v > u {
        let (su, sv) = ((u - x0) / (x1 - x0), (v - x0) / (x1 - x0))
        ((v - u) / 2 * (2 - su - sv), (v - u) / 2 * (su + sv))
      } else { (0, 0) }
    }
    let area(xs) = {
      let (lo, hi) = bounds(xs.first(), xs.last())
      let w = (0.0,) * n
      for i in range(n - 1) {
        let (w0, w1) = trapezoid(xs.at(i), xs.at(i + 1), lo, hi)
        w.at(i) += w0
        w.at(i + 1) += w1
      }
      w
    }
    let w = area(xs)
    let value = sign * w.zip(ys).map(((wi, y)) => wi * y).sum()
    // y at a bound, for its uncertainty: linear between the points around it
    let at(x) = {
      let i = calc.max(0, calc.min(n - 2, range(n - 1).position(i => xs.at(i + 1) >= x)))
      let (x0, x1) = (xs.at(i), xs.at(i + 1))
      if x1 == x0 { ys.at(i) } else { ys.at(i) + (ys.at(i + 1) - ys.at(i)) * (x - x0) / (x1 - x0) }
    }
    let from-y = if points.yerr == none { 0 } else { w.zip(points.yerr).map(((wi, e)) => calc.pow(wi * e, 2)).sum() }
    // x uncertainties: moving x_i changes only the two trapezoids next to it (central differences).
    // Written out in a loop: closures over the points would be hashed with them on every call.
    let from-x = 0
    if points.xerr != none {
      let width = xs.last() - xs.first()
      for i in range(n) {
        let h = 1e-6 * calc.max(calc.abs(xs.at(i)), width)
        let change = 0
        for (d, s) in ((h, 1), (-h, -1)) {
          let x = xs.at(i) + d
          let lo = if moves-lo and i == 0 { x } else if moves-lo { xs.first() } else { lo }
          let hi = if moves-hi and i == n - 1 { x } else if moves-hi { xs.last() } else { hi }
          // the trapezoids on both sides, cut at [lo, hi]
          for (j, x0, x1) in ((i - 1, if i > 0 { xs.at(i - 1) }, x), (i, x, if i < n - 1 { xs.at(i + 1) })) {
            if x0 != none and x1 != none {
              let (u, v) = (calc.max(x0, lo), calc.min(x1, hi))
              if x1 > x0 and v > u {
                let (su, sv) = ((u - x0) / (x1 - x0), (v - x0) / (x1 - x0))
                change += s * (v - u) / 2 * ((2 - su - sv) * ys.at(j) + (su + sv) * ys.at(j + 1))
              }
            }
          }
        }
        from-x += calc.pow(change / (2 * h) * points.xerr.at(i), 2)
      }
    }
    let edges = ((at(a.float), a.uncertainty), (at(b.float), b.uncertainty))
      .filter(((f, u)) => u != none and u > 0)
      .map(((f, u)) => f * f * u * u)
      .sum(default: 0)
    (value, from-y + from-x + edges, none)
  }
  // measured points have known uncertainties: Student's t only for fits
  let spec = intervals.parse(confidence)
  let spec = if not is-regression and spec != none and spec.at("distribution", default: none) == "t" {
    spec + (distribution: "normal")
  } else { spec }
  let factor = if spec == none { 1 } else { intervals.factor(spec, dof) }
  let uncertainty = if variance > 0 { factor * calc.sqrt(variance) }
  utility.result-value(value, uncertainty, multiply-unit((yu, xu)), float: float)
}
