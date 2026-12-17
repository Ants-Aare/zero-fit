// Regressions from known parameter values instead of data: `zfit.regression.known.linear(a: ..., b: ...)`
// and the same for every model of `zfit.regression`, e.g. to show or use a function fitted with
// another program. The results work like fits with `zfit.display`, `zfit.map` and `zfit.derive`; there
// are no data points, so `display.plot` draws only the curve (over `domain`) and has no prediction band.

/// A straight line $y = a x + b$, from known parameters instead of data.
///
/// The parameters are zero-calc quantities with the given uncertainties. `r-squared` and `dof` are shown and used only when given.
///
/// ```example
/// #let reg = zfit.regression.known.linear(a: "-0.251+-0.01", b: "0.00419+-0.000452")
/// #zfit.display.equation(reg)
/// ```
///
/// -> dictionary
#let linear(
  /// The parameters `a` (slope) and `b` (intercept) by name: floats, strings like `"1.2+-0.1"`, zero quantities or zero-calc results. -> any
  ..parameters,
  /// The unit of x. With `x-unit` or `y-unit`, the parameters get the units of the model (and quantities are converted to them); without, they keep their own. -> none | str | function | content
  x-unit: none,
  /// The unit of y, like `x-unit`. -> none | str | function | content
  y-unit: none,
  /// The covariance matrix of the parameters, in their order and units, if it is known: it replaces their uncertainties. Without, the parameters are independent. -> none | array
  covariance: none,
  /// The degrees of freedom of the original fit, for confidence intervals with Student's $t$. -> none | int | float
  dof: none,
  /// The $R^2$ of the original fit, shown by `display.equation` and `display.table`. -> none | int | float
  r-squared: none,
  /// The x range of the function: where `display.plot` draws it and `zfit.map` samples it, e.g. `(0, 20)`. -> none | array
  domain: none,
  /// `true` returns plain floats instead of zero-calc quantities: the parameters (`reg.a`) and their uncertainties in `reg.uncertainties`. -> bool
  float: false,
) = {
  import "models.typ"
  models.known(
    "linear",
    parameters,
    x-unit: x-unit,
    y-unit: y-unit,
    covariance: covariance,
    dof: dof,
    r-squared: r-squared,
    domain: domain,
    float: float,
  )
}

/// A parabola $y = a x^2 + b x + c$, from known parameters instead of data.
///
/// The parameters are zero-calc quantities with the given uncertainties. `r-squared` and `dof` are shown and used only when given.
///
/// ```example
/// #zfit.display.equation(zfit.regression.known.quadratic(a: -4.9, b: "12.1+-0.3", c: 1))
/// ```
///
/// -> dictionary
#let quadratic(
  /// The parameters `a`, `b` and `c` by name: floats, strings like `"1.2+-0.1"`, zero quantities or zero-calc results. -> any
  ..parameters,
  /// The unit of x. With `x-unit` or `y-unit`, the parameters get the units of the model (and quantities are converted to them); without, they keep their own. -> none | str | function | content
  x-unit: none,
  /// The unit of y, like `x-unit`. -> none | str | function | content
  y-unit: none,
  /// The covariance matrix of the parameters, in their order and units, if it is known: it replaces their uncertainties. Without, the parameters are independent. -> none | array
  covariance: none,
  /// The degrees of freedom of the original fit, for confidence intervals with Student's $t$. -> none | int | float
  dof: none,
  /// The $R^2$ of the original fit, shown by `display.equation` and `display.table`. -> none | int | float
  r-squared: none,
  /// The x range of the function: where `display.plot` draws it and `zfit.map` samples it, e.g. `(0, 20)`. -> none | array
  domain: none,
  /// `true` returns plain floats instead of zero-calc quantities: the parameters (`reg.a`) and their uncertainties in `reg.uncertainties`. -> bool
  float: false,
) = {
  import "models.typ"
  models.known(
    "quadratic",
    parameters,
    x-unit: x-unit,
    y-unit: y-unit,
    covariance: covariance,
    dof: dof,
    r-squared: r-squared,
    domain: domain,
    float: float,
  )
}

/// A polynomial $y = a x^n + b x^(n-1) + ...$; its degree is the number of parameters minus one, from known parameters instead of data.
///
/// The parameters are zero-calc quantities with the given uncertainties. `r-squared` and `dof` are shown and used only when given.
///
/// ```example
/// #zfit.display.equation(zfit.regression.known.polynomial(a: 0.5, b: -2, c: 0, d: 3))
/// ```
///
/// -> dictionary
#let polynomial(
  /// The parameters `a`, `b`, `c`, ... from the highest power by name: floats, strings like `"1.2+-0.1"`, zero quantities or zero-calc results. -> any
  ..parameters,
  /// The unit of x. With `x-unit` or `y-unit`, the parameters get the units of the model (and quantities are converted to them); without, they keep their own. -> none | str | function | content
  x-unit: none,
  /// The unit of y, like `x-unit`. -> none | str | function | content
  y-unit: none,
  /// The covariance matrix of the parameters, in their order and units, if it is known: it replaces their uncertainties. Without, the parameters are independent. -> none | array
  covariance: none,
  /// The degrees of freedom of the original fit, for confidence intervals with Student's $t$. -> none | int | float
  dof: none,
  /// The $R^2$ of the original fit, shown by `display.equation` and `display.table`. -> none | int | float
  r-squared: none,
  /// The x range of the function: where `display.plot` draws it and `zfit.map` samples it, e.g. `(0, 20)`. -> none | array
  domain: none,
  /// `true` returns plain floats instead of zero-calc quantities: the parameters (`reg.a`) and their uncertainties in `reg.uncertainties`. -> bool
  float: false,
) = {
  import "models.typ"
  models.known(
    "polynomial",
    parameters,
    x-unit: x-unit,
    y-unit: y-unit,
    covariance: covariance,
    dof: dof,
    r-squared: r-squared,
    domain: domain,
    float: float,
  )
}

/// An exponential $y = a e^(b x)$, from known parameters instead of data.
///
/// The parameters are zero-calc quantities with the given uncertainties. `r-squared` and `dof` are shown and used only when given.
///
/// ```example
/// #zfit.display.equation(zfit.regression.known.exponential(a: "1.00+-0.02", b: "-0.049+-0.001", x-unit: "s"))
/// ```
///
/// -> dictionary
#let exponential(
  /// The parameters `a` and `b` by name: floats, strings like `"1.2+-0.1"`, zero quantities or zero-calc results. -> any
  ..parameters,
  /// The unit of x. With `x-unit` or `y-unit`, the parameters get the units of the model (and quantities are converted to them); without, they keep their own. -> none | str | function | content
  x-unit: none,
  /// The unit of y, like `x-unit`. -> none | str | function | content
  y-unit: none,
  /// The covariance matrix of the parameters, in their order and units, if it is known: it replaces their uncertainties. Without, the parameters are independent. -> none | array
  covariance: none,
  /// The degrees of freedom of the original fit, for confidence intervals with Student's $t$. -> none | int | float
  dof: none,
  /// The $R^2$ of the original fit, shown by `display.equation` and `display.table`. -> none | int | float
  r-squared: none,
  /// The x range of the function: where `display.plot` draws it and `zfit.map` samples it, e.g. `(0, 20)`. -> none | array
  domain: none,
  /// `true` returns plain floats instead of zero-calc quantities: the parameters (`reg.a`) and their uncertainties in `reg.uncertainties`. -> bool
  float: false,
) = {
  import "models.typ"
  models.known(
    "exponential",
    parameters,
    x-unit: x-unit,
    y-unit: y-unit,
    covariance: covariance,
    dof: dof,
    r-squared: r-squared,
    domain: domain,
    float: float,
  )
}

/// A logarithm $y = a ln(x) + b$, from known parameters instead of data.
///
/// The parameters are zero-calc quantities with the given uncertainties. `r-squared` and `dof` are shown and used only when given.
///
/// ```example
/// #zfit.display.equation(zfit.regression.known.logarithmic(a: 2.1, b: "0.4+-0.1"))
/// ```
///
/// -> dictionary
#let logarithmic(
  /// The parameters `a` and `b` by name: floats, strings like `"1.2+-0.1"`, zero quantities or zero-calc results. -> any
  ..parameters,
  /// The unit of x. With `x-unit` or `y-unit`, the parameters get the units of the model (and quantities are converted to them); without, they keep their own. -> none | str | function | content
  x-unit: none,
  /// The unit of y, like `x-unit`. -> none | str | function | content
  y-unit: none,
  /// The covariance matrix of the parameters, in their order and units, if it is known: it replaces their uncertainties. Without, the parameters are independent. -> none | array
  covariance: none,
  /// The degrees of freedom of the original fit, for confidence intervals with Student's $t$. -> none | int | float
  dof: none,
  /// The $R^2$ of the original fit, shown by `display.equation` and `display.table`. -> none | int | float
  r-squared: none,
  /// The x range of the function: where `display.plot` draws it and `zfit.map` samples it, e.g. `(0, 20)`. -> none | array
  domain: none,
  /// `true` returns plain floats instead of zero-calc quantities: the parameters (`reg.a`) and their uncertainties in `reg.uncertainties`. -> bool
  float: false,
) = {
  import "models.typ"
  models.known(
    "logarithmic",
    parameters,
    x-unit: x-unit,
    y-unit: y-unit,
    covariance: covariance,
    dof: dof,
    r-squared: r-squared,
    domain: domain,
    float: float,
  )
}

/// A power law $y = a x^b$, from known parameters instead of data.
///
/// The parameters are zero-calc quantities with the given uncertainties. `r-squared` and `dof` are shown and used only when given.
///
/// ```example
/// #zfit.display.equation(zfit.regression.known.power(a: 3, b: "-0.5+-0.02"))
/// ```
///
/// -> dictionary
#let power(
  /// The parameters `a` and `b` by name: floats, strings like `"1.2+-0.1"`, zero quantities or zero-calc results. -> any
  ..parameters,
  /// The unit of x. With `x-unit` or `y-unit`, the parameters get the units of the model (and quantities are converted to them); without, they keep their own. -> none | str | function | content
  x-unit: none,
  /// The unit of y, like `x-unit`. -> none | str | function | content
  y-unit: none,
  /// The covariance matrix of the parameters, in their order and units, if it is known: it replaces their uncertainties. Without, the parameters are independent. -> none | array
  covariance: none,
  /// The degrees of freedom of the original fit, for confidence intervals with Student's $t$. -> none | int | float
  dof: none,
  /// The $R^2$ of the original fit, shown by `display.equation` and `display.table`. -> none | int | float
  r-squared: none,
  /// The x range of the function: where `display.plot` draws it and `zfit.map` samples it, e.g. `(0, 20)`. -> none | array
  domain: none,
  /// `true` returns plain floats instead of zero-calc quantities: the parameters (`reg.a`) and their uncertainties in `reg.uncertainties`. -> bool
  float: false,
) = {
  import "models.typ"
  models.known(
    "power",
    parameters,
    x-unit: x-unit,
    y-unit: y-unit,
    covariance: covariance,
    dof: dof,
    r-squared: r-squared,
    domain: domain,
    float: float,
  )
}

/// The Michaelis–Menten equation $v = (V_"max" S) / (K_M + S)$, from known parameters instead of data.
///
/// The parameters are zero-calc quantities with the given uncertainties. `r-squared` and `dof` are shown and used only when given.
///
/// ```example
/// #zfit.display.equation(zfit.regression.known.michaelis-menten(
///   V-max: "4.9+-0.2",
///   K-M: "2.1+-0.3",
///   x-unit: "mmol L^-1",
///   y-unit: "µmol min^-1",
/// ))
/// ```
///
/// -> dictionary
#let michaelis-menten(
  /// The parameters `V-max` and `K-M` (`V_max` and `K_M` work too) by name: floats, strings like `"1.2+-0.1"`, zero quantities or zero-calc results. -> any
  ..parameters,
  /// The unit of x. With `x-unit` or `y-unit`, the parameters get the units of the model (and quantities are converted to them); without, they keep their own. -> none | str | function | content
  x-unit: none,
  /// The unit of y, like `x-unit`. -> none | str | function | content
  y-unit: none,
  /// The covariance matrix of the parameters, in their order and units, if it is known: it replaces their uncertainties. Without, the parameters are independent. -> none | array
  covariance: none,
  /// The degrees of freedom of the original fit, for confidence intervals with Student's $t$. -> none | int | float
  dof: none,
  /// The $R^2$ of the original fit, shown by `display.equation` and `display.table`. -> none | int | float
  r-squared: none,
  /// The x range of the function: where `display.plot` draws it and `zfit.map` samples it, e.g. `(0, 20)`. -> none | array
  domain: none,
  /// `true` returns plain floats instead of zero-calc quantities: the parameters (`reg.a`) and their uncertainties in `reg.uncertainties`. -> bool
  float: false,
) = {
  import "models.typ"
  models.known(
    "michaelis-menten",
    parameters,
    x-unit: x-unit,
    y-unit: y-unit,
    covariance: covariance,
    dof: dof,
    r-squared: r-squared,
    domain: domain,
    float: float,
  )
}

/// A four-parameter dose–response curve $y = "Bottom" + ("Top" - "Bottom") / (1 + ("EC"_50 / x)^(n_H))$, or with log doses when `log-ec50` is given instead of `ec50`, from known parameters instead of data.
///
/// The parameters are zero-calc quantities with the given uncertainties. `r-squared` and `dof` are shown and used only when given.
///
/// ```example
/// #zfit.display.equation(zfit.regression.known.dose-response(bottom: 0, top: 100, ec50: "1.2+-0.2", hill: 1.1))
/// ```
///
/// -> dictionary
#let dose-response(
  /// The parameters `bottom`, `top`, `ec50` (or `log-ec50`) and `hill` by name: floats, strings like `"1.2+-0.1"`, zero quantities or zero-calc results. -> any
  ..parameters,
  /// The unit of x. With `x-unit` or `y-unit`, the parameters get the units of the model (and quantities are converted to them); without, they keep their own. -> none | str | function | content
  x-unit: none,
  /// The unit of y, like `x-unit`. -> none | str | function | content
  y-unit: none,
  /// The covariance matrix of the parameters, in their order and units, if it is known: it replaces their uncertainties. Without, the parameters are independent. -> none | array
  covariance: none,
  /// The degrees of freedom of the original fit, for confidence intervals with Student's $t$. -> none | int | float
  dof: none,
  /// The $R^2$ of the original fit, shown by `display.equation` and `display.table`. -> none | int | float
  r-squared: none,
  /// The x range of the function: where `display.plot` draws it and `zfit.map` samples it, e.g. `(0, 20)`. -> none | array
  domain: none,
  /// `true` returns plain floats instead of zero-calc quantities: the parameters (`reg.a`) and their uncertainties in `reg.uncertainties`. -> bool
  float: false,
) = {
  import "models.typ"
  models.known(
    "dose-response",
    parameters,
    x-unit: x-unit,
    y-unit: y-unit,
    covariance: covariance,
    dof: dof,
    r-squared: r-squared,
    domain: domain,
    float: float,
  )
}

/// A logistic curve $y = K / (1 + e^(-r (x - x_0)))$, from known parameters instead of data.
///
/// The parameters are zero-calc quantities with the given uncertainties. `r-squared` and `dof` are shown and used only when given.
///
/// ```example
/// #zfit.display.equation(zfit.regression.known.logistic(K: 1.8, r: "0.9+-0.1", x0: 6))
/// ```
///
/// -> dictionary
#let logistic(
  /// The parameters `K`, `r` and `x0` by name: floats, strings like `"1.2+-0.1"`, zero quantities or zero-calc results. -> any
  ..parameters,
  /// The unit of x. With `x-unit` or `y-unit`, the parameters get the units of the model (and quantities are converted to them); without, they keep their own. -> none | str | function | content
  x-unit: none,
  /// The unit of y, like `x-unit`. -> none | str | function | content
  y-unit: none,
  /// The covariance matrix of the parameters, in their order and units, if it is known: it replaces their uncertainties. Without, the parameters are independent. -> none | array
  covariance: none,
  /// The degrees of freedom of the original fit, for confidence intervals with Student's $t$. -> none | int | float
  dof: none,
  /// The $R^2$ of the original fit, shown by `display.equation` and `display.table`. -> none | int | float
  r-squared: none,
  /// The x range of the function: where `display.plot` draws it and `zfit.map` samples it, e.g. `(0, 20)`. -> none | array
  domain: none,
  /// `true` returns plain floats instead of zero-calc quantities: the parameters (`reg.a`) and their uncertainties in `reg.uncertainties`. -> bool
  float: false,
) = {
  import "models.typ"
  models.known(
    "logistic",
    parameters,
    x-unit: x-unit,
    y-unit: y-unit,
    covariance: covariance,
    dof: dof,
    r-squared: r-squared,
    domain: domain,
    float: float,
  )
}

/// The modified Gompertz growth curve $y = A exp(-exp((mu_m e) / A (lambda - x) + 1))$, from known parameters instead of data.
///
/// The parameters are zero-calc quantities with the given uncertainties. `r-squared` and `dof` are shown and used only when given.
///
/// ```example
/// #zfit.display.equation(zfit.regression.known.gompertz(A: 4.2, mu: "0.61+-0.04", lambda: 2.5, x-unit: "h"))
/// ```
///
/// -> dictionary
#let gompertz(
  /// The parameters `A`, `mu` and `lambda` by name: floats, strings like `"1.2+-0.1"`, zero quantities or zero-calc results. -> any
  ..parameters,
  /// The unit of x. With `x-unit` or `y-unit`, the parameters get the units of the model (and quantities are converted to them); without, they keep their own. -> none | str | function | content
  x-unit: none,
  /// The unit of y, like `x-unit`. -> none | str | function | content
  y-unit: none,
  /// The covariance matrix of the parameters, in their order and units, if it is known: it replaces their uncertainties. Without, the parameters are independent. -> none | array
  covariance: none,
  /// The degrees of freedom of the original fit, for confidence intervals with Student's $t$. -> none | int | float
  dof: none,
  /// The $R^2$ of the original fit, shown by `display.equation` and `display.table`. -> none | int | float
  r-squared: none,
  /// The x range of the function: where `display.plot` draws it and `zfit.map` samples it, e.g. `(0, 20)`. -> none | array
  domain: none,
  /// `true` returns plain floats instead of zero-calc quantities: the parameters (`reg.a`) and their uncertainties in `reg.uncertainties`. -> bool
  float: false,
) = {
  import "models.typ"
  models.known(
    "gompertz",
    parameters,
    x-unit: x-unit,
    y-unit: y-unit,
    covariance: covariance,
    dof: dof,
    r-squared: r-squared,
    domain: domain,
    float: float,
  )
}

/// A Gaussian peak $y = A e^(-(x - mu)^2 / (2 sigma^2))$, plus a baseline $y_0$ when `y0` is given, from known parameters instead of data.
///
/// The parameters are zero-calc quantities with the given uncertainties. `r-squared` and `dof` are shown and used only when given.
///
/// ```example
/// #zfit.display.equation(zfit.regression.known.gaussian(A: 1.2, mu: "450+-1", sigma: 12, y0: 0.05))
/// ```
///
/// -> dictionary
#let gaussian(
  /// The parameters `A`, `mu`, `sigma` and optionally `y0` by name: floats, strings like `"1.2+-0.1"`, zero quantities or zero-calc results. -> any
  ..parameters,
  /// The unit of x. With `x-unit` or `y-unit`, the parameters get the units of the model (and quantities are converted to them); without, they keep their own. -> none | str | function | content
  x-unit: none,
  /// The unit of y, like `x-unit`. -> none | str | function | content
  y-unit: none,
  /// The covariance matrix of the parameters, in their order and units, if it is known: it replaces their uncertainties. Without, the parameters are independent. -> none | array
  covariance: none,
  /// The degrees of freedom of the original fit, for confidence intervals with Student's $t$. -> none | int | float
  dof: none,
  /// The $R^2$ of the original fit, shown by `display.equation` and `display.table`. -> none | int | float
  r-squared: none,
  /// The x range of the function: where `display.plot` draws it and `zfit.map` samples it, e.g. `(0, 20)`. -> none | array
  domain: none,
  /// `true` returns plain floats instead of zero-calc quantities: the parameters (`reg.a`) and their uncertainties in `reg.uncertainties`. -> bool
  float: false,
) = {
  import "models.typ"
  models.known(
    "gaussian",
    parameters,
    x-unit: x-unit,
    y-unit: y-unit,
    covariance: covariance,
    dof: dof,
    r-squared: r-squared,
    domain: domain,
    float: float,
  )
}

/// Any model written as Typst math, like for `zfit.regression.custom`, from known parameters instead of data.
///
/// The parameters are zero-calc quantities with the given uncertainties; without `x-unit` and `y-unit`, they keep their own units.
///
/// ```example
/// #let reg = zfit.regression.known.custom(
///   $y(t) = A e^(-k t)$,
///   A: zi.m("2.0+-0.1"),
///   k: "0.31+-0.02",
///   domain: (0, 10),
///   dof: 8,
/// )
/// #zfit.display.equation(reg)
///
/// #lq.diagram(width: 9cm, height: 5cm, ..zfit.display.plot(reg, band: "confidence", label: none))
/// ```
///
/// -> dictionary
#let custom(
  /// The model as a math equation, e.g. `$y = a x + b$`, `$v(S) = (V S)/(K_M + S)$` or `$a e^(-k t)$`. -> content
  model,
  /// The parameters of the model by name, e.g. `A: "2.0+-0.1"` (`K_M` works for `K-M`): floats, strings like `"1.2+-0.1"`, zero quantities or zero-calc results. -> any
  ..parameters,
  /// The unit of x. With `x-unit` or `y-unit`, the parameters get the units of the model (and quantities are converted to them); without, they keep their own. -> none | str | function | content
  x-unit: none,
  /// The unit of y, like `x-unit`. -> none | str | function | content
  y-unit: none,
  /// The covariance matrix of the parameters, in their order and units, if it is known: it replaces their uncertainties. Without, the parameters are independent. -> none | array
  covariance: none,
  /// The degrees of freedom of the original fit, for confidence intervals with Student's $t$. -> none | int | float
  dof: none,
  /// The $R^2$ of the original fit, shown by `display.equation` and `display.table`. -> none | int | float
  r-squared: none,
  /// The x range of the function: where `display.plot` draws it and `zfit.map` samples it, e.g. `(0, 20)`. -> none | array
  domain: none,
  /// `true` returns plain floats instead of zero-calc quantities: the parameters (`reg.a`) and their uncertainties in `reg.uncertainties`. -> bool
  float: false,
) = {
  import "models.typ"
  assert(
    type(model) == content,
    message: "zero-fit: the model must be a math equation like $y = a x + b$, got " + repr(model),
  )
  models.known(
    model,
    parameters,
    x-unit: x-unit,
    y-unit: y-unit,
    covariance: covariance,
    dof: dof,
    r-squared: r-squared,
    domain: domain,
    float: float,
  )
}
