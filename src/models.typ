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
#let zc-units = zero-calc.impl.units

#let letters = "abcdefghijklmnopqrstuvwxyz".clusters()
#let symbol(name) = math.equation(block: false, if name.len() == 1 { eval(name, mode: "math") } else {
  math.upright(name)
})
#let mul-units(..units) = zc-units.multiply-unit(units.pos())
#let inv-unit(unit) = zc-units.invert-unit(unit)
#let pow-unit(unit, exponent) = zc-units.pow-unit(unit, exponent)

#let preset(model, names, plugin, units, symbolic, equation, methods: ()) = (
  model: model,
  methods: methods,
  names: names,
  labels: names.map(n => (n, symbol(n))).to-dict(),
  plugin: plugin,
  units: units,
  symbolic: symbolic,
  equation: equation,
  x-label: $x$,
  y-label: $y$,
)

/// y = a xⁿ + b xⁿ⁻¹ + ... (parameters from the highest power)
#let polynomial(degree) = {
  assert(
    type(degree) == int and degree >= 1 and degree < letters.len(),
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
    if degree == 1 { "linear" } else if degree == 2 { "quadratic" } else { "polynomial" },
    names,
    (preset: "polynomial", degree: degree),
    (xu, yu, p) => powers.map(k => mul-units(yu, pow-unit(inv-unit(xu), k))),
    (x, y) => $#y = #terms(j => math.italic(names.at(j)), x).join($+$)$,
    (term, x, y) => $#y = #terms(j => term(names.at(j), j == 0), x).join()$,
  )
}

/// y = a e^(b x)
#let exponential = preset(
  "exponential",
  ("a", "b"),
  (preset: "exponential"),
  (xu, yu, p) => (yu, inv-unit(xu)),
  (x, y) => $#y = a e^(b #x)$,
  (term, x, y) => $#y = #term("a", true) thin e^(#term("b", true) thin #x)$,
  methods: ("log-linear",),
)

/// y = a ln(x) + b
#let logarithmic = preset(
  "logarithmic",
  ("a", "b"),
  (preset: "logarithmic"),
  (xu, yu, p) => (yu, yu),
  (x, y) => $#y = a ln(#x) + b$,
  (term, x, y) => $#y = #term("a", true) thin ln(#x) #term("b", false)$,
)

/// y = a x^b
#let power = preset(
  "power",
  ("a", "b"),
  (preset: "power"),
  (xu, yu, p) => (mul-units(yu, pow-unit(inv-unit(xu), calc.round(p.at(1), digits: 2))), none),
  (x, y) => $#y = a #x^b$,
  (term, x, y) => $#y = #term("a", true) thin #x^(#term("b", true))$,
  methods: ("log-log",),
)

#let constants = (e: calc.e, pi: calc.pi, tau: calc.tau)
#let call-functions = (
  exp: "exp",
  ln: "ln",
  sqrt: "sqrt",
  abs: "abs",
  sin: "sin",
  cos: "cos",
  tan: "tan",
  arcsin: "asin",
  arccos: "acos",
  arctan: "atan",
  asin: "asin",
  acos: "acos",
  atan: "atan",
  sinh: "sinh",
  cosh: "cosh",
  tanh: "tanh",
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
  let tree = zero-calc.impl.arithmetic.tree(equation)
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
    units: (xu, yu, p) => names.map(n => utility.resolve-unit(units.at(n, default: none))),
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
  utility.none-to-nan(cbor(fitter.evaluate(cbor.encode((model: plugin-model, params: params, x: xs)))).y)
}

/// x with f(x) = y for each y (nan where there is none). `domain`: where to
/// search, (when it's none it uses the measured range extended by half its width).
#let invert(plugin-model, params, ys, data, domain: none) = {
  utility.none-to-nan(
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
  assert(type(float) == bool, message: "zero-fit: `float` must be true or false, got " + repr(float))
  assert(
    type(guess) == dictionary,
    message: "zero-fit: `guess` must be a dictionary of start values by parameter name, e.g. (a: 1.5), got "
      + repr(guess),
  )
  let guess = utility.by-name(guess, model.names, "guess")
  let (data, excluded) = utility.split-excluded(utility.read-data(x, y, xerr, yerr, x-unit, y-unit), exclude)
  utility.assert-enough-points(data, model.names.len(), model.model)
  let solution = fit(
    model,
    data,
    guess: model.names.map(n => if n in guess { utility.read-value(guess.at(n)).float }),
    method: method,
    max-iterations: max-iterations,
    tolerance: tolerance,
  )
  utility.make-result(model, data, solution, float: float, excluded: excluded)
}
