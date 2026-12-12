/// Fit a straight line $y = a x + b$ to data with uncertainties and units.
///
/// The slope `a` gets the unit of y per x, the intercept `b` the unit of y. Parameters with uncertainties can go straight into `zcalc` calculations.
///
/// Returns a dictionary with every parameter as a zero-calc quantity (`reg.a`, `reg.b`, ...), `r-squared`, `chi-squared` and `reduced-chi-squared` (weighted fits), `dof`, `method` and `fit` (plain floats, used by `zfit.map` and `zfit.display`).
///
/// ```example
/// #let reg = zfit.regression.linear(
///   (0, 0.25, 0.5, 0.75, 1.0),
///   (0.002, 0.151, 0.297, 0.452, 0.598),
///   x-unit: "mg mL^-1",
/// )
/// #zfit.display.equation(reg, x: $c$, y: $A$)
///
/// #lq.diagram(width: 9cm, height: 5cm, ..zfit.display.plot(reg, label: none))
///
/// // read a concentration off the line
/// #let (c, _) = zfit.map(reg, y: 0.35)
/// $A = 0.35 => c = #zi.declare("mg mL^-1")(calc.round(c.first(), digits: 3))$
/// ```
///
/// -> dictionary
#let linear(
  /// The independent values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2+-0.1"`. Quantities in different units are converted to the unit of the first one. -> array
  x,
  /// The dependent values, the same kinds as `x`. -> array
  y,
  /// Uncertainties of `x`: an array, or one value for all points. `none` takes them from the values if they carry one, `0` ignores them. -> none | int | float | array
  xerr: none,
  /// Uncertainties of `y`: an array, or one value for all points. `none` takes them from the values if they carry one, `0` ignores them. -> none | int | float | array
  yerr: none,
  /// The unit of `x`: given to plain numbers, and quantities are converted to it before fitting. E.g. `zi.s`, `zi.declare("mol L^-1")` or `"mol L^-1"`. -> none | str | function | content
  x-unit: none,
  /// The unit of `y`, like `x-unit`. -> none | str | function | content
  y-unit: none,
  /// Start values by parameter name, e.g. `(a: 2)`. The built-in models already start from their exact or linearised solution, so this only changes where the fit starts. -> dictionary
  guess: (:),
  /// `auto` picks from the uncertainties: ordinary least squares without, weighted least squares with `yerr`, effective variance with `xerr`. `"ordinary"` ignores all uncertainties, `"weighted"` ignores those in `x`, `"effective-variance"` needs uncertainties in `x`. -> auto | str
  method: auto,
  /// Points to leave out of the fit, e.g. where a curve levels off. They are kept in `reg.fit.excluded` and drawn lighter by `zfit.display.plot`. An x value (`5`, `zi.s(5)`), a range `(from: 40)`, `(to: 10)` or `(from: 40, to: 60)` (inclusive), a function of x like `x => x > 40` (x as a float in the unit of the regression), or an array of these. -> none | int | float | str | content | dictionary | function | array
  exclude: none,
  /// `true` returns plain floats instead of zero-calc quantities: the parameters (`reg.a`), their uncertainties in `reg.uncertainties` and the statistics. -> bool
  float: false,
) = {
  import "models.typ"
  models.regress(
    models.polynomial(1),
    x,
    y,
    xerr,
    yerr,
    x-unit,
    y-unit,
    guess: guess,
    method: method,
    float: float,
    exclude: exclude,
  )
}

/// Fit a parabola $y = a x^2 + b x + c$ to data with uncertainties and units.
///
/// Same as `zfit.regression.polynomial` with `degree: 2`.
///
/// Returns a dictionary with every parameter as a zero-calc quantity (`reg.a`, `reg.b`, ...), `r-squared`, `chi-squared` and `reduced-chi-squared` (weighted fits), `dof`, `method` and `fit` (plain floats, used by `zfit.map` and `zfit.display`).
///
/// ```example
/// #let reg = zfit.regression.quadratic(
///   (0, 0.2, 0.4, 0.6, 0.8, 1.0),
///   (1.02, 2.73, 3.65, 3.84, 3.18, 1.88),
///   x-unit: "s",
///   y-unit: "m",
/// )
/// #zfit.display.equation(reg, x: $t$, y: $h$)
///
/// #lq.diagram(width: 9cm, height: 5cm, ..zfit.display.plot(reg, label: none))
/// ```
///
/// -> dictionary
#let quadratic(
  /// The independent values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2+-0.1"`. Quantities in different units are converted to the unit of the first one. -> array
  x,
  /// The dependent values, the same kinds as `x`. -> array
  y,
  /// Uncertainties of `x`: an array, or one value for all points. `none` takes them from the values if they carry one, `0` ignores them. -> none | int | float | array
  xerr: none,
  /// Uncertainties of `y`: an array, or one value for all points. `none` takes them from the values if they carry one, `0` ignores them. -> none | int | float | array
  yerr: none,
  /// The unit of `x`: given to plain numbers, and quantities are converted to it before fitting. E.g. `zi.s`, `zi.declare("mol L^-1")` or `"mol L^-1"`. -> none | str | function | content
  x-unit: none,
  /// The unit of `y`, like `x-unit`. -> none | str | function | content
  y-unit: none,
  /// Start values by parameter name, e.g. `(a: 2)`. The built-in models already start from their exact or linearised solution, so this only changes where the fit starts. -> dictionary
  guess: (:),
  /// `auto` picks from the uncertainties: ordinary least squares without, weighted least squares with `yerr`, effective variance with `xerr`. `"ordinary"` ignores all uncertainties, `"weighted"` ignores those in `x`, `"effective-variance"` needs uncertainties in `x`. -> auto | str
  method: auto,
  /// Points to leave out of the fit, e.g. where a curve levels off. They are kept in `reg.fit.excluded` and drawn lighter by `zfit.display.plot`. An x value (`5`, `zi.s(5)`), a range `(from: 40)`, `(to: 10)` or `(from: 40, to: 60)` (inclusive), a function of x like `x => x > 40` (x as a float in the unit of the regression), or an array of these. -> none | int | float | str | content | dictionary | function | array
  exclude: none,
  /// `true` returns plain floats instead of zero-calc quantities: the parameters (`reg.a`), their uncertainties in `reg.uncertainties` and the statistics. -> bool
  float: false,
) = {
  import "models.typ"
  models.regress(
    models.polynomial(2),
    x,
    y,
    xerr,
    yerr,
    x-unit,
    y-unit,
    guess: guess,
    method: method,
    float: float,
    exclude: exclude,
  )
}

/// Fit a polynomial $y = a x^n + b x^(n-1) + ...$ of any degree to data with uncertainties and units.
///
/// The parameters are named from the highest power down: for `degree: 3`, $y = a x^3 + b x^2 + c x + d$.
///
/// Returns a dictionary with every parameter as a zero-calc quantity (`reg.a`, `reg.b`, ...), `r-squared`, `chi-squared` and `reduced-chi-squared` (weighted fits), `dof`, `method` and `fit` (plain floats, used by `zfit.map` and `zfit.display`).
///
/// ```example
/// #let xs = range(11)
/// #let reg = zfit.regression.polynomial(
///   xs,
///   (3.1, 3.5, 3.2, 2.4, 1.6, 1.3, 1.5, 2.6, 4.4, 7.2, 11.0),
///   degree: 3,
/// )
/// #zfit.display.equation(reg, round: (uncertainty-precision: 1))
///
/// #lq.diagram(width: 9cm, height: 5cm, ..zfit.display.plot(reg, label: none))
/// ```
///
/// -> dictionary
#let polynomial(
  /// The independent values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2+-0.1"`. Quantities in different units are converted to the unit of the first one. -> array
  x,
  /// The dependent values, the same kinds as `x`. -> array
  y,
  /// The highest power, at least 1. The parameters are named `a`, `b`, `c`, ... starting from the highest power. -> int
  degree: 2,
  /// Uncertainties of `x`: an array, or one value for all points. `none` takes them from the values if they carry one, `0` ignores them. -> none | int | float | array
  xerr: none,
  /// Uncertainties of `y`: an array, or one value for all points. `none` takes them from the values if they carry one, `0` ignores them. -> none | int | float | array
  yerr: none,
  /// The unit of `x`: given to plain numbers, and quantities are converted to it before fitting. E.g. `zi.s`, `zi.declare("mol L^-1")` or `"mol L^-1"`. -> none | str | function | content
  x-unit: none,
  /// The unit of `y`, like `x-unit`. -> none | str | function | content
  y-unit: none,
  /// Start values by parameter name, e.g. `(a: 2)`. The built-in models already start from their exact or linearised solution, so this only changes where the fit starts. -> dictionary
  guess: (:),
  /// `auto` picks from the uncertainties: ordinary least squares without, weighted least squares with `yerr`, effective variance with `xerr`. `"ordinary"` ignores all uncertainties, `"weighted"` ignores those in `x`, `"effective-variance"` needs uncertainties in `x`. -> auto | str
  method: auto,
  /// Points to leave out of the fit, e.g. where a curve levels off. They are kept in `reg.fit.excluded` and drawn lighter by `zfit.display.plot`. An x value (`5`, `zi.s(5)`), a range `(from: 40)`, `(to: 10)` or `(from: 40, to: 60)` (inclusive), a function of x like `x => x > 40` (x as a float in the unit of the regression), or an array of these. -> none | int | float | str | content | dictionary | function | array
  exclude: none,
  /// `true` returns plain floats instead of zero-calc quantities: the parameters (`reg.a`), their uncertainties in `reg.uncertainties` and the statistics. -> bool
  float: false,
) = {
  import "models.typ"
  models.regress(
    models.polynomial(degree),
    x,
    y,
    xerr,
    yerr,
    x-unit,
    y-unit,
    guess: guess,
    method: method,
    float: float,
    exclude: exclude,
  )
}

/// Fit an exponential $y = a e^(b x)$, e.g. a decay or growth curve, to data with uncertainties and units.
///
/// By default the curve is fitted directly. `method: "log-linear"` fits a straight line to $ln|y|$ instead, the classic linearisation; it weights the data differently, so the results differ for real data.
///
/// Returns a dictionary with every parameter as a zero-calc quantity (`reg.a`, `reg.b`, ...), `r-squared`, `chi-squared` and `reduced-chi-squared` (weighted fits), `dof`, `method` and `fit` (plain floats, used by `zfit.map` and `zfit.display`).
///
/// ```example
/// #let reg = zfit.regression.exponential(
///   (0, 10, 20, 30, 40, 50, 60),
///   (1.00, 0.62, 0.37, 0.23, 0.14, 0.09, 0.05),
///   yerr: 0.02,
///   x-unit: "min",
/// )
/// #zfit.display.equation(reg, x: $t$, y: $c$) \
/// half-life: #zcalc.div(-calc.ln(2), reg.b)
///
/// #lq.diagram(width: 9cm, height: 5cm, ..zfit.display.plot(reg, label: none))
/// ```
///
/// -> dictionary
#let exponential(
  /// The independent values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2+-0.1"`. Quantities in different units are converted to the unit of the first one. -> array
  x,
  /// The dependent values, the same kinds as `x`. -> array
  y,
  /// Uncertainties of `x`: an array, or one value for all points. `none` takes them from the values if they carry one, `0` ignores them. -> none | int | float | array
  xerr: none,
  /// Uncertainties of `y`: an array, or one value for all points. `none` takes them from the values if they carry one, `0` ignores them. -> none | int | float | array
  yerr: none,
  /// The unit of `x`: given to plain numbers, and quantities are converted to it before fitting. E.g. `zi.s`, `zi.declare("mol L^-1")` or `"mol L^-1"`. -> none | str | function | content
  x-unit: none,
  /// The unit of `y`, like `x-unit`. -> none | str | function | content
  y-unit: none,
  /// Start values by parameter name, e.g. `(a: 2)`. The built-in models already start from their exact or linearised solution, so this only changes where the fit starts. -> dictionary
  guess: (:),
  /// `auto` picks from the uncertainties: ordinary least squares without, weighted least squares with `yerr`, effective variance with `xerr`. `"ordinary"` ignores all uncertainties, `"weighted"` ignores those in `x`, `"effective-variance"` needs uncertainties in `x`. `"log-linear"` fits $ln|y| = ln|a| + b x$ as a straight line, with the uncertainties propagated to first order. -> auto | str
  method: auto,
  /// Points to leave out of the fit, e.g. where a curve levels off. They are kept in `reg.fit.excluded` and drawn lighter by `zfit.display.plot`. An x value (`5`, `zi.s(5)`), a range `(from: 40)`, `(to: 10)` or `(from: 40, to: 60)` (inclusive), a function of x like `x => x > 40` (x as a float in the unit of the regression), or an array of these. -> none | int | float | str | content | dictionary | function | array
  exclude: none,
  /// `true` returns plain floats instead of zero-calc quantities: the parameters (`reg.a`), their uncertainties in `reg.uncertainties` and the statistics. -> bool
  float: false,
) = {
  import "models.typ"
  models.regress(
    models.exponential,
    x,
    y,
    xerr,
    yerr,
    x-unit,
    y-unit,
    guess: guess,
    method: method,
    float: float,
    exclude: exclude,
  )
}

/// Fit a logarithm $y = a ln(x) + b$ to data with uncertainties and units.
///
/// All x values must be positive. The model is linear in its parameters, so the fit is exact without a start value.
///
/// Returns a dictionary with every parameter as a zero-calc quantity (`reg.a`, `reg.b`, ...), `r-squared`, `chi-squared` and `reduced-chi-squared` (weighted fits), `dof`, `method` and `fit` (plain floats, used by `zfit.map` and `zfit.display`).
///
/// ```example
/// #let reg = zfit.regression.logarithmic(
///   (1, 2, 5, 10, 20, 50, 100),
///   (0.48, 1.95, 3.81, 5.32, 6.70, 8.62, 10.1),
/// )
/// #zfit.display.equation(reg)
///
/// #lq.diagram(width: 9cm, height: 5cm, ..zfit.display.plot(reg, label: none))
/// ```
///
/// -> dictionary
#let logarithmic(
  /// The independent values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2+-0.1"`. Quantities in different units are converted to the unit of the first one. -> array
  x,
  /// The dependent values, the same kinds as `x`. -> array
  y,
  /// Uncertainties of `x`: an array, or one value for all points. `none` takes them from the values if they carry one, `0` ignores them. -> none | int | float | array
  xerr: none,
  /// Uncertainties of `y`: an array, or one value for all points. `none` takes them from the values if they carry one, `0` ignores them. -> none | int | float | array
  yerr: none,
  /// The unit of `x`: given to plain numbers, and quantities are converted to it before fitting. E.g. `zi.s`, `zi.declare("mol L^-1")` or `"mol L^-1"`. -> none | str | function | content
  x-unit: none,
  /// The unit of `y`, like `x-unit`. -> none | str | function | content
  y-unit: none,
  /// Start values by parameter name, e.g. `(a: 2)`. The built-in models already start from their exact or linearised solution, so this only changes where the fit starts. -> dictionary
  guess: (:),
  /// `auto` picks from the uncertainties: ordinary least squares without, weighted least squares with `yerr`, effective variance with `xerr`. `"ordinary"` ignores all uncertainties, `"weighted"` ignores those in `x`, `"effective-variance"` needs uncertainties in `x`. -> auto | str
  method: auto,
  /// Points to leave out of the fit, e.g. where a curve levels off. They are kept in `reg.fit.excluded` and drawn lighter by `zfit.display.plot`. An x value (`5`, `zi.s(5)`), a range `(from: 40)`, `(to: 10)` or `(from: 40, to: 60)` (inclusive), a function of x like `x => x > 40` (x as a float in the unit of the regression), or an array of these. -> none | int | float | str | content | dictionary | function | array
  exclude: none,
  /// `true` returns plain floats instead of zero-calc quantities: the parameters (`reg.a`), their uncertainties in `reg.uncertainties` and the statistics. -> bool
  float: false,
) = {
  import "models.typ"
  models.regress(
    models.logarithmic,
    x,
    y,
    xerr,
    yerr,
    x-unit,
    y-unit,
    guess: guess,
    method: method,
    float: float,
    exclude: exclude,
  )
}

/// Fit a power law $y = a x^b$ to data with uncertainties and units.
///
/// All x values must be positive. `method: "log-log"` fits a straight line to $ln|y|$ against $ln x$ instead.
///
/// Returns a dictionary with every parameter as a zero-calc quantity (`reg.a`, `reg.b`, ...), `r-squared`, `chi-squared` and `reduced-chi-squared` (weighted fits), `dof`, `method` and `fit` (plain floats, used by `zfit.map` and `zfit.display`).
///
/// ```example
/// #let reg = zfit.regression.power(
///   (0.5, 1, 2, 3, 4, 6, 8),
///   (0.71, 2.05, 5.6, 10.5, 16.1, 29.2, 45.6),
/// )
/// #zfit.display.equation(reg)
///
/// #lq.diagram(width: 9cm, height: 5cm, ..zfit.display.plot(reg, label: none))
/// ```
///
/// -> dictionary
#let power(
  /// The independent values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2+-0.1"`. Quantities in different units are converted to the unit of the first one. -> array
  x,
  /// The dependent values, the same kinds as `x`. -> array
  y,
  /// Uncertainties of `x`: an array, or one value for all points. `none` takes them from the values if they carry one, `0` ignores them. -> none | int | float | array
  xerr: none,
  /// Uncertainties of `y`: an array, or one value for all points. `none` takes them from the values if they carry one, `0` ignores them. -> none | int | float | array
  yerr: none,
  /// The unit of `x`: given to plain numbers, and quantities are converted to it before fitting. E.g. `zi.s`, `zi.declare("mol L^-1")` or `"mol L^-1"`. -> none | str | function | content
  x-unit: none,
  /// The unit of `y`, like `x-unit`. -> none | str | function | content
  y-unit: none,
  /// Start values by parameter name, e.g. `(a: 2)`. The built-in models already start from their exact or linearised solution, so this only changes where the fit starts. -> dictionary
  guess: (:),
  /// `auto` picks from the uncertainties: ordinary least squares without, weighted least squares with `yerr`, effective variance with `xerr`. `"ordinary"` ignores all uncertainties, `"weighted"` ignores those in `x`, `"effective-variance"` needs uncertainties in `x`. `"log-log"` fits $ln|y| = ln|a| + b ln(x)$ as a straight line, with the uncertainties propagated to first order. -> auto | str
  method: auto,
  /// Points to leave out of the fit, e.g. where a curve levels off. They are kept in `reg.fit.excluded` and drawn lighter by `zfit.display.plot`. An x value (`5`, `zi.s(5)`), a range `(from: 40)`, `(to: 10)` or `(from: 40, to: 60)` (inclusive), a function of x like `x => x > 40` (x as a float in the unit of the regression), or an array of these. -> none | int | float | str | content | dictionary | function | array
  exclude: none,
  /// `true` returns plain floats instead of zero-calc quantities: the parameters (`reg.a`), their uncertainties in `reg.uncertainties` and the statistics. -> bool
  float: false,
) = {
  import "models.typ"
  models.regress(
    models.power,
    x,
    y,
    xerr,
    yerr,
    x-unit,
    y-unit,
    guess: guess,
    method: method,
    float: float,
    exclude: exclude,
  )
}

/// Fit any model written as Typst math, e.g. $v(S) = (V S)/(K_M + S)$, to data with uncertainties and units.
///
/// The variable is the argument on the left side ($S$ above), or $x$ without one. Every other symbol is a parameter, except $e$, $pi$ and $tau$. Supported: `+ - dot times`, fractions, implicit products, powers, `sqrt`, `root`, `e^..`, `exp`, `ln`, `log`, `log_b`, `sin`, `cos`, `tan`, `arcsin`, `arccos`, `arctan`, `sinh`, `cosh`, `tanh`, `abs` and `|..|`.
///
/// The fit runs in a wasm plugin (the levenberg-marquardt crate) and tries many start values by itself, so `guess` is only needed for models with many local minima, like a sine.
///
/// Returns a dictionary with every parameter as a zero-calc quantity (`reg.V`, `reg.K-M`, ...), `r-squared`, `chi-squared` and `reduced-chi-squared` (weighted fits), `dof`, `method` and `fit` (plain floats, used by `zfit.map` and `zfit.display`).
///
/// ```example
/// #let reg = zfit.regression.custom(
///   $v(S) = (v_max S)/(K_M + S)$,
///   (0.1, 0.25, 0.5, 1, 2, 4, 8, 16),
///   (8.1, 17.6, 29.5, 46.0, 63.2, 77.5, 87.9, 94.0),
///   units: (v-max: "µmol min^-1", K-M: "mmol L^-1"),
/// )
/// #zfit.display.equation(reg, r-squared: false)
///
/// #lq.diagram(width: 9cm, height: 5cm, ..zfit.display.plot(reg, label: none))
/// ```
///
/// -> dictionary
#let custom(
  /// The model as a math equation, e.g. `$y = a x + b$`, `$v(S) = (V S)/(K_M + S)$` or `$a e^(-k t)$`. -> content
  model,
  /// The independent values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2+-0.1"`. Quantities in different units are converted to the unit of the first one. -> array
  x,
  /// The dependent values, the same kinds as `x`. -> array
  y,
  /// Uncertainties of `x`: an array, or one value for all points. `none` takes them from the values if they carry one, `0` ignores them. -> none | int | float | array
  xerr: none,
  /// Uncertainties of `y`: an array, or one value for all points. `none` takes them from the values if they carry one, `0` ignores them. -> none | int | float | array
  yerr: none,
  /// The unit of `x`: given to plain numbers, and quantities are converted to it before fitting. E.g. `zi.s`, `zi.declare("mol L^-1")` or `"mol L^-1"`. -> none | str | function | content
  x-unit: none,
  /// The unit of `y`, like `x-unit`. -> none | str | function | content
  y-unit: none,
  /// Start values by parameter name, e.g. `(K-M: 1.5)` (`K_M` works too). Needed for models with many local minima, like a sine. -> dictionary
  guess: (:),
  /// Units of the parameters by name, e.g. `(V: "µmol min^-1")`. Parameters without one have no unit. -> dictionary
  units: (:),
  /// `auto` picks from the uncertainties: ordinary least squares without, weighted least squares with `yerr`, effective variance with `xerr`. `"ordinary"` ignores all uncertainties, `"weighted"` ignores those in `x`, `"effective-variance"` needs uncertainties in `x`. -> auto | str
  method: auto,
  /// Points to leave out of the fit, e.g. where a curve levels off. They are kept in `reg.fit.excluded` and drawn lighter by `zfit.display.plot`. An x value (`5`, `zi.s(5)`), a range `(from: 40)`, `(to: 10)` or `(from: 40, to: 60)` (inclusive), a function of x like `x => x > 40` (x as a float in the unit of the regression), or an array of these. -> none | int | float | str | content | dictionary | function | array
  exclude: none,
  /// `true` returns plain floats instead of zero-calc quantities: the parameters (`reg.a`), their uncertainties in `reg.uncertainties` and the statistics. -> bool
  float: false,
  /// The evaluation budget per fit, times the number of parameters plus one. -> int
  max-iterations: 200,
  /// The relative change in the parameters and the sum of squares at which the fit stops. -> float
  tolerance: 1e-12,
) = {
  import "models.typ"
  import "utility.typ"
  let names = models.custom(model).names
  models.regress(
    models.custom(model, units: utility.by-name(units, names, "units")),
    x,
    y,
    xerr,
    yerr,
    x-unit,
    y-unit,
    guess: guess,
    method: method,
    float: float,
    exclude: exclude,
    max-iterations: max-iterations,
    tolerance: tolerance,
  )
}
