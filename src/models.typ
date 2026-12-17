// models.typ — what a model is, and running it through the plugin.
//
// A model is a dictionary:
//   model      name in the result ("linear", "exponential", "custom", ...)
//   names      parameter names, also the keys of the result
//   labels     parameter name -> math content for display
//   plugin     the model for the wasm plugin: (preset: "polynomial",
//              degree: 2), (preset: "exponential"), ... or for custom
//              models (expr: tree, params: n), see plugin/src/model.rs
//   units      (x-unit, y-unit, params) => unit of every parameter
//   symbolic   (x, y) => the model as an equation with symbols
//   equation   (term, x, y) => the model with values, or none (custom);
//              `term(name, lead)` displays a parameter, see display.typ
//   x-label, y-label   default axis symbols
//   methods    methods besides ordinary/weighted/effective-variance, e.g.
//              ("log-linear",) for the exponential

#import "utility.typ"
// #import "@preview/zero-calc:0.7.1"
#import "lib/zero-calc/src/zero-calc.typ": (
  impl.arithmetic.constants,
  impl.arithmetic.functions,
  impl.arithmetic.tree as parse-tree,
  impl.units.invert-unit,
  impl.units.multiply-unit,
  impl.units.pow-unit,
  impl.units.resolve-unit,
  impl.utility.read-value,
)

#let fitter = plugin("zero-fit.wasm")
// `float` is a parameter of some functions below, which hides the type
#let nan = float.nan

#let read-data(x, y, xerr, yerr, x-unit, y-unit) = {
  let xs = utility.read-axis(x, xerr, x-unit, "x")
  let ys = utility.read-axis(y, yerr, y-unit, "y")
  utility.assert-same-length(xs.values, ys.values)
  (
    x: xs.values,
    y: ys.values,
    xerr: xs.errors,
    yerr: ys.errors,
    x-unit: xs.unit,
    y-unit: ys.unit,
  )
}
#let regression-result(model, data, solution, float: false, excluded: none, free: none, fixed: (), bounds: (:)) = {
  let n = data.x.len()
  let p = solution.params
  let names = model.names
  let errors = if solution.covariance == none { (none,) * p.len() } else {
    range(p.len()).map(j => {
      let c = solution.covariance.at(j).at(j)
      if c != none and utility.is-finite(c) and c >= 0 { calc.sqrt(c) }
    })
  }
  let residuals = range(n).map(i => {
    let f = solution.fitted.at(i)
    if f == none { nan } else { data.y.at(i) - f }
  })
  let y-mean = data.y.sum() / n
  let ss-res = residuals.map(r => r * r).sum()
  let ss-tot = data.y.map(v => (v - y-mean) * (v - y-mean)).sum()
  let scale = calc.max(data.y.map(v => v * v).sum(), 1e-300)
  let r-squared = if ss-tot <= 1e-24 * scale { if ss-res <= 1e-20 * scale { 1.0 } else { 0.0 } } else {
    1 - ss-res / ss-tot
  }
  let dof = n - if free != none { free } else { p.len() }
  let chi-squared = if solution.weighted { solution.chi-squared }
  let reduced = if solution.weighted { chi-squared / dof }
  let units = (model.units)(data.x-unit, data.y-unit, p)

  let parameters = (:)
  for (j, name) in names.enumerate() {
    parameters.insert(name, if float { p.at(j) } else {
      utility.parameter-quantity(p.at(j), errors.at(j), units.at(j), constant: name in fixed)
    })
  }
  let values = if float {
    (
      uncertainties: names.zip(errors).to-dict(),
      r-squared: r-squared,
      chi-squared: chi-squared,
      reduced-chi-squared: reduced,
    )
  } else {
    (
      r-squared: utility.statistic(r-squared),
      chi-squared: utility.statistic(chi-squared),
      reduced-chi-squared: utility.statistic(reduced),
    )
  }

  let result = (
    model: model.model,
    parameters: parameters,
    ..values,
    dof: dof,
    method: solution.method,
    fit: (
      names: names,
      labels: model.labels,
      values: names.zip(p).to-dict(),
      errors: names.zip(errors).to-dict(),
      covariance: solution.covariance,
      units: names.zip(units).to-dict(),
      r-squared: r-squared,
      chi-squared: chi-squared,
      reduced-chi-squared: reduced,
      residuals: residuals,
      converged: solution.converged,
      plugin-model: model.plugin,
      expr: model.expr,
      params: p,
      x-unit: data.x-unit,
      y-unit: data.y-unit,
      x-range: (calc.min(..data.x), calc.max(..data.x)),
      data: (x: data.x, y: data.y, xerr: data.xerr, yerr: data.yerr),
      excluded: excluded,
      fixed: fixed,
      bounds: bounds,
      equation: model.equation,
      symbolic: model.symbolic,
      x-label: model.x-label,
      y-label: model.y-label,
      n: n,
    ),
  )
  for (name, value) in parameters {
    if name not in result { result.insert(name, value) }
  }
  result
}

#let assert-enough-points(data, m, model) = {
  let n = data.x.len()
  assert(
    n > m,
    message: "zero-fit: a "
      + model
      + " regression has "
      + str(m)
      + " parameters and needs at least "
      + str(m + 1)
      + " data points to estimate their uncertainties, got "
      + str(n),
  )
}

#let none-to-nan(values) = values.map(v => if v == none { float.nan } else { v })

#let split-excluded(data, exclude) = {
  let n = data.x.len()
  let mask = if exclude == none { (false,) * n } else {
    let x-value(v) = utility.read-float(v, data.x-unit)
    let close(a, b) = a == b or calc.abs(a - b) <= 1e-9 * calc.max(calc.abs(a), calc.abs(b))
    let is-range(e) = type(e) == dictionary and e.len() > 0 and e.keys().all(k => k in ("from", "to"))
    let rule(e) = if type(e) == function {
      x => {
        let out = e(x)
        assert(
          type(out) == bool,
          message: "zero-fit: the `exclude` function must return true or false, got " + repr(out),
        )
        out
      }
    } else if is-range(e) {
      let lo = if e.at("from", default: none) == none { -float.inf } else { x-value(e.from) }
      let hi = if e.at("to", default: none) == none { float.inf } else { x-value(e.to) }
      x => (lo <= x or close(x, lo)) and (x <= hi or close(x, hi))
    } else {
      assert(
        type(e) not in (array, dictionary) or "info" in e or "float" in e,
        message: "zero-fit: `exclude` takes x values, ranges like (from: 40, to: 60) or a function x => bool, got "
          + repr(e),
      )
      let v = x-value(e)
      assert(
        data.x.any(x => close(x, v)),
        message: "zero-fit: `exclude` has " + repr(e) + ", but there is no data point at x = " + str(v),
      )
      x => close(x, v)
    }
    let rules = if type(exclude) == array { exclude.map(rule) } else { (rule(exclude),) }
    data.x.map(x => rules.any(r => r(x)))
  }
  let pick(values, keep) = if values == none { none } else {
    values.zip(mask).filter(((_, m)) => m != keep).map(((v, _)) => v)
  }
  let part(keep) = (
    x: pick(data.x, keep),
    y: pick(data.y, keep),
    xerr: pick(data.xerr, keep),
    yerr: pick(data.yerr, keep),
  )
  (data + part(true), part(false))
}

#let letters = "abcdefghijklmnopqrstuvwxyz".clusters()
#let symbol(name) = math.equation(block: false, if name.len() == 1 { eval(name, mode: "math") } else {
  math.upright(name)
})

#let preset(model, names, plugin, units, symbolic, equation, methods: (), expr: none) = (
  model: model,
  methods: methods,
  names: names,
  labels: names.map(n => (n, symbol(n))).to-dict(),
  plugin: plugin,
  expr: expr,
  units: units,
  symbolic: symbolic,
  equation: equation,
  x-label: $x$,
  y-label: $y$,
)

/// y = a xⁿ + b xⁿ⁻¹ + ... (parameters from the highest power)
#let polynomial(degree, constant: false) = {
  // degree 0 (a constant) only for derivatives and known parameters, not for fits
  assert(
    type(degree) == int and degree >= (if constant { 0 } else { 1 }) and degree < letters.len(),
    message: "zero-fit: the polynomial degree must be an integer between 1 and 25, got " + repr(degree),
  )
  let names = letters.slice(0, degree + 1)
  let powers = range(degree, -1, step: -1)
  let terms(coefficient, x) = powers
    .enumerate()
    .map(((j, k)) => {
      let c = coefficient(j)
      if k == 0 { c } else if k == 1 { $#c thin #x$ } else { $#c thin #x^#k$ }
    })
  preset(
    if degree == 0 { "constant" } else if degree == 1 { "linear" } else if degree == 2 { "quadratic" } else {
      "polynomial"
    },
    names,
    (preset: "polynomial", degree: degree),
    (xu, yu, p) => powers.map(k => multiply-unit((yu, pow-unit(xu, -k)))),
    (x, y) => $#y = #terms(j => math.italic(names.at(j)), x).join($+$)$,
    (term, x, y) => $#y = #terms(j => term(names.at(j), j == 0), x).join()$,
    expr: ("add", ..powers.enumerate().map(((j, k)) => ("mul", ("p", j), ("pow", ("x",), ("num", float(k)))))),
  )
}

/// y = a e^(b x)
#let exponential = preset(
  "exponential",
  ("a", "b"),
  (preset: "exponential"),
  (xu, yu, p) => (yu, invert-unit(xu)),
  (x, y) => $#y = a e^(b #x)$,
  (term, x, y) => $#y = #term("a", true) thin e^(#term("b", true) thin #x)$,
  methods: ("log-linear",),
  expr: ("mul", ("p", 0), ("exp", ("mul", ("p", 1), ("x",)))),
)

/// y = a ln(x) + b
#let logarithmic = preset(
  "logarithmic",
  ("a", "b"),
  (preset: "logarithmic"),
  (xu, yu, p) => (yu, yu),
  (x, y) => $#y = a ln(#x) + b$,
  (term, x, y) => $#y = #term("a", true) thin ln(#x) #term("b", false)$,
  expr: ("add", ("mul", ("p", 0), ("ln", ("x",))), ("p", 1)),
)

/// y = a x^b
#let power = preset(
  "power",
  ("a", "b"),
  (preset: "power"),
  (xu, yu, p) => (
    multiply-unit((yu, pow-unit(xu, -calc.round(p.at(1), digits: 2)))),
    none,
  ),
  (x, y) => $#y = a #x^b$,
  (term, x, y) => $#y = #term("a", true) thin #x^(#term("b", true))$,
  methods: ("log-log",),
  expr: ("mul", ("p", 0), ("pow", ("x",), ("p", 1))),
)

// --- models with start values from the data --------------------------------------------
//
// The plugin fits these as expressions. `start(data)` gives start values for every parameter,
// from the shape of the data; `positive` lists parameters whose sign does not matter (σ²).

#let par(i) = ("p", i)
#let num(v) = ("num", float(v))
#let var = ("x",)

/// The points sorted by x, as (x, y) pairs.
#let sorted-points(data) = range(data.x.len()).sorted(key: i => data.x.at(i)).map(i => (data.x.at(i), data.y.at(i)))

/// Least-squares straight line through the points: (slope, intercept), or none.
#let line-through(xs, ys) = {
  if xs.len() < 2 { return none }
  let (mx, my) = (xs.sum() / xs.len(), ys.sum() / ys.len())
  let sxx = xs.map(v => (v - mx) * (v - mx)).sum()
  if sxx == 0 { return none }
  let slope = xs.zip(ys).map(((a, b)) => (a - mx) * (b - my)).sum() / sxx
  (slope, my - slope * mx)
}

/// The x where the sorted points first cross `level`, interpolated (in log x if `log` and the x are
/// positive); the x of the point nearest to `level` if they never cross.
#let crossing(points, level, log: false) = {
  for i in range(1, points.len()) {
    let ((x0, y0), (x1, y1)) = (points.at(i - 1), points.at(i))
    if (y0 - level) * (y1 - level) <= 0 and y0 != y1 {
      let t = (level - y0) / (y1 - y0)
      return if log and x0 > 0 and x1 > 0 { calc.exp(calc.ln(x0) + t * (calc.ln(x1) - calc.ln(x0))) } else {
        x0 + t * (x1 - x0)
      }
    }
  }
  points.sorted(key: q => calc.abs(q.at(1) - level)).first().at(0)
}

#let finite(..values) = values.pos().all(utility.is-finite)

#let expression-model(name, names, labels, expr, units, symbolic, start, x-label: $x$, y-label: $y$, positive: ()) = (
  model: name,
  methods: (),
  names: names,
  labels: names.zip(labels).to-dict(),
  plugin: (expr: expr, params: names.len()),
  expr: expr,
  units: units,
  symbolic: symbolic,
  equation: none,
  x-label: x-label,
  y-label: y-label,
  start: start,
  positive: positive,
)

/// v = V_max S / (K_M + S)
#let michaelis-menten = expression-model(
  "michaelis-menten",
  ("V-max", "K-M"),
  ($V_"max"$, $K_M$),
  ("div", ("mul", par(0), var), ("add", par(1), var)),
  (xu, yu, q) => (yu, xu),
  (x, y) => $#y = (V_"max" #x) / (K_M + #x)$,
  data => {
    // Hanes–Woolf: S/v = S/V_max + K_M/V_max
    let points = sorted-points(data).filter(((x, y)) => x > 0 and y > 0)
    let line = line-through(points.map(q => q.at(0)), points.map(((x, y)) => x / y))
    if line != none and line.at(0) > 0 and line.at(1) > 0 and finite(..line) {
      let v = 1 / line.at(0)
      return (v, line.at(1) * v)
    }
    let v = 1.2 * calc.max(..data.y)
    (v, crossing(sorted-points(data), v / 2))
  },
  x-label: $S$,
  y-label: $v$,
)

/// y = Bottom + (Top − Bottom) / (1 + (EC50 / x)^n), or with log10 doses
/// y = Bottom + (Top − Bottom) / (1 + 10^((log EC50 − x) n))
#let dose-response(log-dose: false) = {
  let (bottom, top, mid, hill) = (par(0), par(1), par(2), par(3))
  let rise = if log-dose {
    ("pow", num(10), ("mul", ("sub", mid, var), hill))
  } else { ("pow", ("div", mid, var), hill) }
  expression-model(
    "dose-response",
    ("bottom", "top", if log-dose { "log-ec50" } else { "ec50" }, "hill"),
    ($"Bottom"$, $"Top"$, if log-dose { $log "EC"_50$ } else { $"EC"_50$ }, $n_H$),
    ("add", bottom, ("div", ("sub", top, bottom), ("add", num(1), rise))),
    (xu, yu, q) => (yu, yu, xu, none),
    if log-dose {
      (x, y) => $#y = "Bottom" + ("Top" - "Bottom") / (1 + 10^((log "EC"_50 - #x) n_H))$
    } else {
      (x, y) => $#y = "Bottom" + ("Top" - "Bottom") / (1 + ("EC"_50 / #x)^(n_H))$
    },
    data => {
      // the plateaus at the lowest and highest dose, the midpoint where the curve crosses half way
      let points = sorted-points(data)
      let rising = points.last().at(1) >= points.first().at(1)
      let (low, high) = (calc.min(..data.y), calc.max(..data.y))
      let (b, t) = if rising { (low, high) } else { (high, low) }
      (b, t, crossing(points, (b + t) / 2, log: not log-dose), 1)
    },
  )
}

/// y = K / (1 + e^(−r (x − x0)))
#let logistic = expression-model(
  "logistic",
  ("K", "r", "x0"),
  ($K$, $r$, $x_0$),
  ("div", par(0), ("add", num(1), ("exp", ("neg", ("mul", par(1), ("sub", var, par(2))))))),
  (xu, yu, q) => (yu, invert-unit(xu), xu),
  (x, y) => $#y = K / (1 + e^(-r (#x - x_0)))$,
  data => {
    // K a bit above the highest value, r and x0 from the logit ln(y / (K − y)) = r (x − x0)
    let points = sorted-points(data)
    let k = 1.05 * calc.max(..data.y)
    let inner = points.filter(((x, y)) => y > 0.02 * k and y < 0.98 * k)
    let line = line-through(inner.map(q => q.at(0)), inner.map(((x, y)) => calc.ln(y / (k - y))))
    if line != none and line.at(0) != 0 and finite(..line) { return (k, line.at(0), -line.at(1) / line.at(0)) }
    let (lo, hi) = (points.first().at(0), points.last().at(0))
    (k, 4 / calc.max(hi - lo, 1e-300), crossing(points, k / 2))
  },
)

/// Modified Gompertz growth (Zwietering 1990): y = A exp(−exp(μ_m e / A (λ − x) + 1))
#let gompertz = expression-model(
  "gompertz",
  ("A", "mu", "lambda"),
  ($A$, $mu_m$, $lambda$),
  (
    "mul",
    par(0),
    ("exp", ("neg", ("exp", ("add", ("mul", ("div", ("mul", par(1), num(calc.e)), par(0)), ("sub", par(2), var)), num(1))))),
  ),
  (xu, yu, q) => (yu, multiply-unit((yu, invert-unit(xu))), xu),
  (x, y) => $#y = A exp(-exp((mu_m e) / A (lambda - #x) + 1))$,
  data => {
    // the steepest rise between neighbouring points and where its tangent leaves zero
    let points = sorted-points(data)
    let a = calc.max(..data.y)
    let steps = range(1, points.len())
      .filter(i => points.at(i).at(0) > points.at(i - 1).at(0))
      .map(i => {
        let ((x0, y0), (x1, y1)) = (points.at(i - 1), points.at(i))
        ((y1 - y0) / (x1 - x0), (x0 + x1) / 2, (y0 + y1) / 2)
      })
    let steepest = steps.sorted(key: s => -s.at(0)).at(0, default: none)
    if steepest == none or steepest.at(0) <= 0 { return (a, a / calc.max(points.last().at(0) - points.first().at(0), 1e-300), points.first().at(0)) }
    let (mu, xm, ym) = steepest
    (a, mu, xm - ym / mu)
  },
)

/// y = A e^(−(x − μ)² / (2σ²)), with `offset` + y0
#let gaussian(offset: false) = {
  let peak = (
    "mul",
    par(0),
    ("exp", ("neg", ("div", ("pow", ("sub", var, par(1)), num(2)), ("mul", num(2), ("pow", par(2), num(2)))))),
  )
  expression-model(
    "gaussian",
    ("A", "mu", "sigma", ..if offset { ("y0",) }),
    ($A$, $mu$, $sigma$, ..if offset { ($y_0$,) }),
    if offset { ("add", peak, par(3)) } else { peak },
    (xu, yu, q) => (yu, xu, xu, ..if offset { (yu,) }),
    if offset {
      (x, y) => $#y = A e^(-(#x - mu)^2 / (2 sigma^2)) + y_0$
    } else {
      (x, y) => $#y = A e^(-(#x - mu)^2 / (2 sigma^2))$
    },
    data => {
      // the highest (or deepest) point above the baseline, σ from the width at half height
      let points = sorted-points(data)
      let base = if offset { calc.min(points.first().at(1), points.last().at(1)) } else { 0 }
      let (top, bottom) = (calc.max(..data.y) - base, calc.min(..data.y) - base)
      let height = if calc.abs(bottom) > calc.abs(top) { bottom } else { top }
      let centre = points.find(((x, y)) => y - base == height).at(0)
      let half = base + height / 2
      let left = points.filter(q => q.at(0) <= centre)
      let right = points.filter(q => q.at(0) >= centre)
      let width = if left.len() > 1 and right.len() > 1 {
        crossing(right, half) - crossing(left.rev(), half)
      } else { 0 }
      let span = points.last().at(0) - points.first().at(0)
      let sigma = if width > 0 { calc.abs(width) / 2.3548 } else { span / 6 }
      (height, centre, sigma, ..if offset { (base,) })
    },
    positive: ("sigma",),
  )
}

// functions written like f(x): zero-calc's and the ones only the plugin evaluates
#let call-functions = (
  functions
    + (
      sqrt: "sqrt",
      abs: "abs",
      asin: "asin",
      acos: "acos",
      atan: "atan",
      sinh: "sinh",
      cosh: "cosh",
      tanh: "tanh",
    )
)

/// zero-calc's equation tree -> the plugin's expression format. Parameters
/// are numbered in order of first appearance (`params` is passed along and
/// returned, as Typst closures can't mutate).
#let to-plugin(node, variable, params) = {
  if "num" in node { return (("num", node.num), params) }
  if "var" in node {
    let name = node.var
    if name == variable { return (("x",), params) }
    if name in constants { return (("num", constants.at(name)), params) }
    let index = params.position(n => n == name)
    if index == none {
      params.push(name)
      index = params.len() - 1
    }
    return (("p", index), params)
  }
  if "call" in node {
    let (argument, params) = to-plugin(node.args.first(), variable, params)
    if node.call in call-functions { return ((call-functions.at(node.call), argument), params) }
    assert(
      node.call != variable,
      message: "zero-fit: `"
        + node.call
        + "(...)` in the model looks like a function call on the variable. Write a multiplication sign if you mean "
        + node.call
        + " times (...).",
    )
    let (factor, params) = to-plugin((var: node.call), variable, params)
    return (("mul", factor, argument), params)
  }
  let children = ()
  for child in node.args {
    let (converted, p) = to-plugin(child, variable, params)
    children.push(converted)
    params = p
  }
  if node.op == "root" { return (("pow", children.at(0), ("div", ("num", 1.0), children.at(1))), params) }
  if node.op == "log" { return (("div", ("ln", children.at(0)), ("ln", children.at(1))), params) }
  ((node.op, ..children), params)
}

/// A model from Typst math: `$v(S) = (V S)/(K_M + S)$`. The variable is the
/// argument on the left side, or `x`. Every other symbol except e, π and τ
/// is a parameter. `units` maps parameter names to units.
#let custom(equation, units: (:)) = {
  assert(
    type(equation) == content and equation.func() == math.equation,
    message: "zero-fit: the model must be a math equation like $y = a x + b$, got " + repr(equation),
  )
  let tree = parse-tree(equation)
  let lhs = tree.lhs
  let variable = "x"
  let y-label = $y$
  if lhs != none and "call" in lhs and lhs.args.len() == 1 and "var" in lhs.args.first() {
    variable = lhs.args.first().var
    y-label = tree.labels.at(lhs.call)
  } else if lhs != none {
    assert("var" in lhs, message: "zero-fit: the left side of the model must be a symbol like $y$ or $f(x)$")
    y-label = tree.labels.at(lhs.var)
  }
  let (expr, names) = to-plugin(tree.rhs, variable, ())
  let uses-variable(node) = (
    node.first() == "x" or (node.first() not in ("num", "p") and node.slice(1).any(uses-variable))
  )
  assert(
    uses-variable(expr),
    message: "zero-fit: the model does not contain the variable `"
      + variable
      + "`. Name the variable on the left side, e.g. $y(t) = A e^(-k t)$.",
  )
  assert(names.len() > 0, message: "zero-fit: the model has no parameters to fit.")
  (
    model: "custom",
    methods: (),
    names: names,
    labels: names.map(n => (n, if n in tree.labels { tree.labels.at(n) } else { symbol(n) })).to-dict(),
    plugin: (expr: expr, params: names.len()),
    expr: expr,
    units: (xu, yu, p) => names.map(n => resolve-unit(units.at(n, default: none))),
    symbolic: (x, y) => equation,
    equation: none,
    x-label: if variable in tree.labels { tree.labels.at(variable) } else { symbol(variable) },
    y-label: y-label,
  )
}

/// Fit `model` to read data (see utility.read-data).
#let fit(model, data, guess: none, method: auto, max-iterations: 200, tolerance: 1e-12) = {
  let out = cbor(fitter.fit(cbor.encode((
    model: model.plugin,
    x: data.x,
    y: data.y,
    xerr: data.xerr,
    yerr: data.yerr,
    guess: guess,
    method: if method == auto { none } else { method },
    max-iterations: max-iterations,
    tolerance: tolerance,
  ))))
  assert(
    out.params.all(v => v != none),
    message: "zero-fit: the fit did not converge to finite parameters. Try a starting point with `guess`.",
  )
  (
    params: out.params,
    covariance: if out.covariance.flatten().all(v => v != none) { out.covariance },
    chi-squared: out.chi-squared,
    method: out.method,
    weighted: out.weighted,
    converged: out.converged,
    evaluations: out.evaluations,
    fitted: out.fitted,
  )
}

/// y at the given x (nan where the model is undefined).
#let evaluate(plugin-model, params, xs) = {
  none-to-nan(cbor(fitter.evaluate(cbor.encode((model: plugin-model, params: params, x: xs)))).y)
}

/// x with f(x) = y for each y (nan where there is none). `domain`: where to
/// search, (when it's none it uses the measured range extended by half its width).
#let invert(plugin-model, params, ys, data, domain: none) = {
  none-to-nan(
    cbor(fitter.invert(cbor.encode((
      model: plugin-model,
      params: params,
      y: ys,
      data-x: data.x,
      data-y: data.y,
      domain: domain,
    )))).x,
  )
}

#let base-methods = ("ordinary", "weighted", "effective-variance")

/// Read the input, fit, and build the result dictionary.
#let regress(
  model,
  x,
  y,
  xerr,
  yerr,
  x-unit,
  y-unit,
  guess: (:),
  fix: (:),
  bounds: (:),
  method: auto,
  float: false,
  exclude: none,
  max-iterations: 200,
  tolerance: 1e-12,
) = {
  let methods = base-methods + model.methods
  assert(
    method == auto or method in methods,
    message: "zero-fit: unknown method "
      + repr(method)
      + " for a "
      + model.model
      + " regression, use auto, "
      + methods.map(repr).join(", "),
  )
  utility.assert-type(float, bool, "float", expected: "true or false")
  utility.assert-type(guess, dictionary, "guess", expected: "a dictionary of start values by parameter name, e.g. (a: 1.5)")
  utility.assert-type(fix, dictionary, "fix", expected: "a dictionary of fixed values by parameter name, e.g. (b: 0)")
  utility.assert-type(bounds, dictionary, "bounds", expected: "a dictionary of ranges by parameter name, e.g. (k: (0, none))")
  let names = model.names
  let guess = utility.by-name(guess, names, "guess")
  let fix = utility.by-name(fix, names, "fix")
  let bounds = utility.by-name(bounds, names, "bounds")
  let (data, excluded) = split-excluded(read-data(x, y, xerr, yerr, x-unit, y-unit), exclude)
  let free = names.filter(n => n not in fix)
  assert(free.len() > 0, message: "zero-fit: every parameter is fixed, there is nothing to fit.")
  assert-enough-points(data, free.len(), model.model)

  // start values: the user's, else those of the model (none: the plugin's own for its presets)
  let start = model.at("start", default: none)
  let start = if start != none { start(data) } else { names.map(_ => none) }
  let start = names.zip(start).map(((n, v)) => if n in guess { read-value(guess.at(n)).float } else { v })
  let finish(solution, free-count, fixed, ranges) = {
    // parameters whose sign does not matter, like σ in σ², are reported positive
    for name in model.at("positive", default: ()) {
      let j = names.position(n => n == name)
      if solution.params.at(j) < 0 {
        solution.params.at(j) *= -1
        if solution.covariance != none {
          for k in range(names.len()) {
            if k != j {
              solution.covariance.at(j).at(k) *= -1
              solution.covariance.at(k).at(j) *= -1
            }
          }
        }
      }
    }
    regression-result(
      model,
      data,
      solution,
      float: float,
      excluded: excluded,
      free: free-count,
      fixed: fixed,
      bounds: ranges,
    )
  }
  if fix.len() == 0 and bounds.len() == 0 {
    let solution = fit(
      model,
      data,
      guess: start,
      method: method,
      max-iterations: max-iterations,
      tolerance: tolerance,
    )
    return finish(solution, none, (), (:))
  }

  // --- fixed parameters and bounds: fit the free parameters of the model's expression ---------------
  assert(
    method == auto or method in base-methods,
    message: "zero-fit: `fix` and `bounds` work with the methods "
      + base-methods.map(repr).join(", ")
      + ", not "
      + repr(method),
  )
  // presets of the plugin start from their own fit without constraints
  let start = if start.all(v => v != none) { start } else {
    let open = fit(model, data, guess: start, method: method, max-iterations: max-iterations, tolerance: tolerance)
    open.params
  }
  let fixed-values = names.zip(start).map(((n, v)) => if n in fix { read-value(fix.at(n)).float } else { v })
  let units = (model.units)(data.x-unit, data.y-unit, fixed-values)
  let in-unit(value, name) = {
    let unit = units.at(names.position(n => n == name))
    utility.to-unit(read-value(value), unit).float
  }
  let fixed = (:)
  for (name, value) in fix { fixed.insert(name, in-unit(value, name)) }
  let ranges = (:)
  for (name, range) in bounds {
    assert(
      name not in fix,
      message: "zero-fit: `" + name + "` is fixed, it can't have bounds too.",
    )
    assert(
      type(range) == array and range.len() == 2 and range != (none, none),
      message: "zero-fit: the bounds of `"
        + name
        + "` must be a pair like (0, 10), (0, none) or (none, 10), got "
        + repr(range),
    )
    let (lo, hi) = range.map(v => if v != none { in-unit(v, name) })
    assert(
      lo == none or hi == none or lo < hi,
      message: "zero-fit: the lower bound of `" + name + "` must be below the upper one, got " + repr(range),
    )
    ranges.insert(name, (lo, hi))
  }

  // a bounded parameter is a transform of a free one (as in MINUIT and lmfit):
  //   two-sided  p = lo + (hi − lo)(sin q + 1) / 2
  //   lower      p = lo − 1 + √(q² + 1)
  //   upper      p = hi + 1 − √(q² + 1)
  let root(q) = ("sqrt", ("add", ("mul", q, q), num(1)))
  let transform(q, (lo, hi)) = if lo != none and hi != none {
    ("add", num(lo), ("mul", num((hi - lo) / 2), ("add", ("sin", q), num(1))))
  } else if lo != none { ("add", num(lo - 1), root(q)) } else { ("sub", num(hi + 1), root(q)) }
  let value-of(q, (lo, hi)) = if lo != none and hi != none { lo + (hi - lo) * (calc.sin(q) + 1) / 2 } else if (
    lo != none
  ) { lo - 1 + calc.sqrt(q * q + 1) } else { hi + 1 - calc.sqrt(q * q + 1) }
  let slope-of(q, (lo, hi)) = if lo != none and hi != none { (hi - lo) / 2 * calc.cos(q) } else if lo != none {
    q / calc.sqrt(q * q + 1)
  } else { -q / calc.sqrt(q * q + 1) }
  let inverse(value, (lo, hi)) = {
    // start strictly inside the bounds: at a bound the transform is flat
    if lo != none and hi != none {
      let u = calc.clamp(2 * (value - lo) / (hi - lo) - 1, -0.98, 0.98)
      calc.asin(u).rad()
    } else {
      let edge = if lo != none { lo } else { hi }
      let room = calc.max(if lo != none { value - lo } else { hi - value }, 0.01 * calc.max(calc.abs(edge), calc.abs(value), 1e-9))
      calc.sqrt(calc.pow(room + 1, 2) - 1)
    }
  }
  let substitute(node, slots) = {
    if node.first() == "p" { return slots.at(node.at(1)) }
    if node.first() in ("num", "x") { return node }
    (node.first(), ..node.slice(1).map(child => substitute(child, slots)))
  }
  let slots = names.map(n => {
    if n in fixed { return num(fixed.at(n)) }
    let q = par(free.position(f => f == n))
    if n in ranges { transform(q, ranges.at(n)) } else { q }
  })
  let constrained = model + (plugin: (expr: substitute(model.expr, slots), params: free.len()))
  let q-start = free.map(n => {
    let value = start.at(names.position(m => m == n))
    if n in ranges { inverse(value, ranges.at(n)) } else { value }
  })
  let solution = fit(
    constrained,
    data,
    guess: q-start,
    method: method,
    max-iterations: max-iterations,
    tolerance: tolerance,
  )

  // back to all parameters: fixed ones exact, the covariance through dp/dq
  let q = solution.params
  let slope = free.enumerate().map(((k, n)) => if n in ranges { slope-of(q.at(k), ranges.at(n)) } else { 1 })
  let params = names.map(n => {
    if n in fixed { return fixed.at(n) }
    let k = free.position(f => f == n)
    if n in ranges { value-of(q.at(k), ranges.at(n)) } else { q.at(k) }
  })
  let covariance = if solution.covariance == none { none } else {
    names.map(a => names.map(b => {
      let (i, j) = (free.position(f => f == a), free.position(f => f == b))
      if i == none or j == none { 0.0 } else { slope.at(i) * slope.at(j) * solution.covariance.at(i).at(j) }
    }))
  }
  finish(solution + (params: params, covariance: covariance), free.len(), fixed.keys(), ranges)
}

// --- regressions from known parameters -------------------------------------------------

/// A regression result for `model` (a regression's name or a math equation) with the given
/// parameter values (`arguments`, by name) instead of a fit, see known.typ.
#let known(
  model,
  parameters,
  x-unit: none,
  y-unit: none,
  covariance: none,
  dof: none,
  r-squared: none,
  domain: none,
  float: false,
  fixed: (),
) = {
  utility.assert-type(float, bool, "float", expected: "true or false")
  assert(parameters.pos().len() == 0, message: "zero-fit: give the parameters by name, e.g. a: 2, b: \"1.2+-0.1\"")
  let parameters = parameters.named()
  let given = parameters.keys().map(k => k.replace("_", "-"))
  // a model dictionary comes from zero-fit itself, e.g. a derivative
  let model = if type(model) == dictionary { model } else if type(model) == content { custom(model) } else {
    let models = (
      linear: () => polynomial(1),
      quadratic: () => polynomial(2),
      // the degree from the number of coefficients; one is a constant
      polynomial: () => polynomial(calc.max(given.len() - 1, 0), constant: true),
      exponential: () => exponential,
      logarithmic: () => logarithmic,
      power: () => power,
      michaelis-menten: () => michaelis-menten,
      dose-response: () => dose-response(log-dose: "log-ec50" in given),
      logistic: () => logistic,
      gompertz: () => gompertz,
      gaussian: () => gaussian(offset: "y0" in given),
    )
    assert(
      type(model) == str and model in models,
      message: "zero-fit: the model must be a math equation like $y = a x + b$ or one of "
        + models.keys().map(repr).join(", ")
        + ", got "
        + repr(model),
    )
    models.at(model)()
  }
  let names = model.names
  let parameters = utility.by-name(parameters, names, "parameters")
  let missing = names.filter(n => n not in parameters)
  assert(
    missing.len() == 0,
    message: "zero-fit: the value of "
      + missing.map(n => "`" + n + "`").join(", ")
      + " is missing: the parameters of the "
      + model.model
      + " model are "
      + names.map(n => "`" + n + "`").join(", "),
  )
  let (xu, yu) = (resolve-unit(x-unit), resolve-unit(y-unit))
  let read = names.map(n => read-value(parameters.at(n)))
  // the units the model gives the parameters (from x-unit and y-unit), else their own
  let targets = (model.units)(xu, yu, read.map(r => r.float))
  let read = names
    .zip(read, targets)
    .map(((name, r, target)) => {
      if target == none or r.unit == none { return utility.to-unit(r, target) }
      import "lib/zero-calc/src/zero-calc.typ": impl.operations.convert-units-to-si, impl.units.equal
      let si(q) = convert-units-to-si(q).at("unit", default: none)
      // like "mol L^-1"
      let text(unit) = {
        let part(pairs, sign) = pairs.map(((u, e)) => if e == "1" and sign == "" { u } else { u + "^" + sign + e })
        (part(unit.numerator, "") + part(unit.denominator, "-")).join(" ")
      }
      assert(
        equal(si(r.data), si(utility.make-quantity(1, unit: target))),
        message: "zero-fit: `"
          + name
          + "` is in "
          + repr(text(r.unit))
          + ", but with x-unit and y-unit the model gives it the unit "
          + repr(text(target)),
      )
      utility.to-unit(r, target)
    })
  let p = read.map(r => r.float)
  let units = read.zip(targets).map(((r, target)) => if target == none { r.unit } else { target })
  let covariance = if covariance != none {
    let size = names.len()
    assert(
      type(covariance) == array
        and covariance.len() == size
        and covariance.all(row => type(row) == array and row.len() == size and row.all(v => type(v) in (int, std.float))),
      message: "zero-fit: `covariance` must be a "
        + str(size)
        + " × "
        + str(size)
        + " array of numbers, in the order of the parameters "
        + names.join(", "),
    )
    covariance.map(row => row.map(std.float))
  } else if read.any(r => r.uncertainty != none) {
    // independent parameters: their uncertainties on the diagonal
    let variance(r) = if r.uncertainty == none { 0.0 } else { calc.pow(r.uncertainty, 2) }
    range(names.len()).map(i => range(names.len()).map(j => if i == j { variance(read.at(i)) } else { 0.0 }))
  }
  let errors = if covariance == none { (none,) * names.len() } else {
    range(names.len()).map(i => if covariance.at(i).at(i) > 0 { calc.sqrt(covariance.at(i).at(i)) })
  }
  assert(
    dof == none or (type(dof) in (int, std.float) and dof > 0),
    message: "zero-fit: `dof` must be none or a positive number of degrees of freedom, got " + repr(dof),
  )
  assert(
    r-squared == none or type(r-squared) in (int, std.float),
    message: "zero-fit: `r-squared` must be none or a number, got " + repr(r-squared),
  )
  let x-range = if domain != none {
    assert(
      type(domain) == array and domain.len() == 2,
      message: "zero-fit: `domain` must be none or a pair like (0, 10), got " + repr(domain),
    )
    domain.map(v => utility.read-float(v, xu))
  }

  let parameters = names
    .enumerate()
    .map(((j, n)) => (
      n,
      if float { p.at(j) } else { utility.parameter-quantity(p.at(j), errors.at(j), units.at(j), constant: n in fixed) },
    ))
    .to-dict()
  let values = if float {
    (uncertainties: names.zip(errors).to-dict(), r-squared: r-squared, chi-squared: none, reduced-chi-squared: none)
  } else {
    (r-squared: utility.statistic(r-squared), chi-squared: none, reduced-chi-squared: none)
  }
  let result = (
    model: model.model,
    parameters: parameters,
    ..values,
    dof: dof,
    method: none,
    fit: (
      names: names,
      labels: model.labels,
      values: names.zip(p).to-dict(),
      errors: names.zip(errors).to-dict(),
      covariance: covariance,
      units: names.zip(units).to-dict(),
      r-squared: r-squared,
      chi-squared: none,
      reduced-chi-squared: none,
      residuals: (),
      converged: true,
      plugin-model: model.plugin,
      expr: model.expr,
      params: p,
      x-unit: xu,
      y-unit: yu,
      x-range: x-range,
      data: (x: (), y: (), xerr: none, yerr: none),
      excluded: none,
      fixed: fixed,
      bounds: (:),
      equation: model.equation,
      symbolic: model.symbolic,
      x-label: model.x-label,
      y-label: model.y-label,
      n: 0,
      known: true,
    ),
  )
  for (name, value) in parameters {
    if name not in result { result.insert(name, value) }
  }
  result
}
