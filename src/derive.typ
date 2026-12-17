/// Differentiate a regression: the derivative $y'(x)$ of the fitted function, as a regression that works like any other with `zfit.display`, `zfit.map` and `zfit.derive` itself.
///
/// The derivative of a polynomial is a polynomial of one degree less (a quadratic becomes a line), of an exponential $a e^(b x)$ the exponential $a b e^(b x)$ and of a power law $a x^b$ the power law $a b x^(b - 1)$, with new parameters whose uncertainties and covariance come from those of the fit. Every other model, including custom ones, keeps its parameters, and its equation becomes the simplified derivative, e.g. $(V_"max" K_M) / (K_M + S)^2$ for the Michaelis–Menten equation. The unit of y becomes the unit of y per x.
///
/// The derivative has no data points: `display.plot` draws it over the x range of the fit, and `zfit.map` gives slopes with uncertainties from the covariance of the parameters.
///
/// ```example
/// #let reg = zfit.regression.quadratic(
///   (0, 0.2, 0.4, 0.6, 0.8, 1.0),
///   (1.02, 2.73, 3.65, 3.84, 3.18, 1.88),
///   x-unit: "s",
///   y-unit: "m",
/// )
/// #let speed = zfit.derive(reg)
/// #zfit.display.equation(reg, x: $t$, y: $h$) \
/// #zfit.display.equation(speed, x: $t$, y: $v$) \
/// #let (_, v) = zfit.map(speed, x: 0.5)
/// $v(0.5 "s") = #v.first()$
///
/// #lq.diagram(width: 9cm, height: 5cm, ..zfit.display.plot(speed, label: none))
/// ```
///
/// -> dictionary
#let derive(
  /// The result of a regression, e.g. from `zfit.regression.linear`, or of `zfit.regression.known`. -> dictionary
  regression,
  /// How often to differentiate: `2` for the second derivative. -> int
  order: 1,
  /// `true` returns plain floats instead of zero-calc quantities, like the regressions. -> bool
  float: false,
) = {
  import "utility.typ"
  import "models.typ"
  import "render.typ": render
  import "lib/zero-calc/src/zero-calc.typ": impl.units.invert-unit, impl.units.multiply-unit
  utility.assert-regression(regression, "derive")
  utility.assert-type(float, bool, "float", expected: "true or false")
  assert(type(order) == int and order >= 1, message: "zero-fit: `order` must be a whole number of at least 1, got " + repr(order))
  let fit = regression.fit
  let (names, p, c) = (fit.names, fit.params, fit.covariance)
  let fixed = fit.at("fixed", default: ())
  let n = names.len()

  // the family of the derivative with its parameters q = g(p) and Jacobian J = ∂q/∂p, if it has one
  let family = if regression.model in ("constant", "linear", "quadratic", "polynomial") {
    let degree = n - 1
    if degree == 0 {
      (models.polynomial(0, constant: true), (0.0,), ((0.0,),))
    } else {
      // a x^n + b x^(n-1) + ... -> n a x^(n-1) + (n-1) b x^(n-2) + ...
      (
        models.polynomial(degree - 1, constant: true),
        range(degree).map(j => (degree - j) * p.at(j)),
        range(degree).map(j => range(n).map(k => if k == j { std.float(degree - j) } else { 0.0 })),
      )
    }
  } else if regression.model == "exponential" {
    // a e^(b x) -> a b e^(b x)
    let (a, b) = p
    (models.exponential, (a * b, b), ((b, a), (0.0, 1.0)))
  } else if regression.model == "power" {
    // a x^b -> a b x^(b - 1)
    let (a, b) = p
    (models.power, (a * b, b - 1), ((b, a), (0.0, 1.0)))
  }

  let (model, values, covariance, constants) = if family != none {
    let (model, q, jacobian) = family
    // C' = J C Jᵀ
    let covariance = if c == none { none } else {
      let jc = jacobian.map(row => range(n).map(k => range(n).map(l => row.at(l) * c.at(l).at(k)).sum()))
      jc.map(row => jacobian.map(other => range(n).map(k => row.at(k) * other.at(k)).sum()))
    }
    // a new parameter is fixed when everything it comes from is
    let constants = model
      .names
      .enumerate()
      .filter(((j, _)) => range(n).all(k => jacobian.at(j).at(k) == 0 or names.at(k) in fixed))
      .map(((_, name)) => name)
    (model, model.names.zip(q).to-dict(), covariance, constants)
  } else {
    // the parameters that are left, the derivative of the expression
    let expr = cbor(models.fitter.differentiate(cbor.encode((expr: fit.expr)))).expr
    let used(node) = if node.first() == "p" { (int(node.at(1)),) } else if node.first() in ("num", "x") { () } else {
      node.slice(1).map(used).flatten()
    }
    let kept = used(expr).dedup().sorted()
    let renumber(node) = if node.first() == "p" { ("p", kept.position(i => i == int(node.at(1)))) } else if (
      node.first() in ("num", "x")
    ) { node } else { (node.first(), ..node.slice(1).map(renumber)) }
    let expr = renumber(expr)
    let names = kept.map(i => names.at(i))
    let n = names.len()
    let p = kept.map(i => p.at(i))
    let c = if c == none or n == 0 { none } else { kept.map(i => kept.map(j => c.at(i).at(j))) }
    let labels = names.map(name => fit.labels.at(name))
    let model = (
      model: "custom",
      methods: (),
      names: names,
      labels: fit.labels,
      plugin: (expr: expr, params: n),
      expr: expr,
      units: (xu, yu, q) => names.map(name => fit.units.at(name)),
      symbolic: (x, y) => $#y = #render(expr, x, i => labels.at(i))$,
      equation: none,
      x-label: fit.x-label,
      y-label: fit.y-label,
    )
    (model, names.zip(p).to-dict(), c, fixed.filter(name => name in names))
  }
  // primes on the original y: one per derivative
  let base = fit.at("base-y-label", default: fit.y-label)
  let count = fit.at("order", default: 0) + 1
  let y-label = utility.prime(base, count)
  let model = model + (x-label: fit.x-label, y-label: y-label)
  let result = models.known(
    model,
    arguments(..values),
    x-unit: fit.x-unit,
    y-unit: multiply-unit((fit.y-unit, invert-unit(fit.x-unit))),
    covariance: covariance,
    dof: regression.dof,
    domain: fit.x-range,
    float: float,
    fixed: constants,
  )
  result.fit.order = count
  result.fit.base-y-label = base
  if order > 1 { derive(result, order: order - 1, float: float) } else { result }
}
