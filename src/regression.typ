// Regressions from known parameters instead of data, as `zfit.regression.known.linear(...)` etc.
#import "known.typ"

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
/// $A = 0.35 => c = #c.first()$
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
  /// Parameters held at a value instead of fitted, by name, e.g. `(b: 0)` for a line through the origin. Values may be quantities. Fixed parameters have no uncertainty and don't count towards the degrees of freedom. -> dictionary
  fix: (:),
  /// Ranges the fitted parameters must stay in, by name: `(k: (0, none))` for $k >= 0$, `(n: (1, 4))`, `(a: (none, 10))`. Values may be quantities. Inside, the fit is the same as without bounds; a parameter that ends up at a bound has no meaningful uncertainty. -> dictionary
  bounds: (:),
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
    fix: fix,
    bounds: bounds,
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
  /// Parameters held at a value instead of fitted, by name, e.g. `(b: 0)` for a line through the origin. Values may be quantities. Fixed parameters have no uncertainty and don't count towards the degrees of freedom. -> dictionary
  fix: (:),
  /// Ranges the fitted parameters must stay in, by name: `(k: (0, none))` for $k >= 0$, `(n: (1, 4))`, `(a: (none, 10))`. Values may be quantities. Inside, the fit is the same as without bounds; a parameter that ends up at a bound has no meaningful uncertainty. -> dictionary
  bounds: (:),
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
    fix: fix,
    bounds: bounds,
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
  /// Parameters held at a value instead of fitted, by name, e.g. `(b: 0)` for a line through the origin. Values may be quantities. Fixed parameters have no uncertainty and don't count towards the degrees of freedom. -> dictionary
  fix: (:),
  /// Ranges the fitted parameters must stay in, by name: `(k: (0, none))` for $k >= 0$, `(n: (1, 4))`, `(a: (none, 10))`. Values may be quantities. Inside, the fit is the same as without bounds; a parameter that ends up at a bound has no meaningful uncertainty. -> dictionary
  bounds: (:),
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
    fix: fix,
    bounds: bounds,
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
  /// Parameters held at a value instead of fitted, by name, e.g. `(b: 0)` for a line through the origin. Values may be quantities. Fixed parameters have no uncertainty and don't count towards the degrees of freedom. -> dictionary
  fix: (:),
  /// Ranges the fitted parameters must stay in, by name: `(k: (0, none))` for $k >= 0$, `(n: (1, 4))`, `(a: (none, 10))`. Values may be quantities. Inside, the fit is the same as without bounds; a parameter that ends up at a bound has no meaningful uncertainty. -> dictionary
  bounds: (:),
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
    fix: fix,
    bounds: bounds,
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
  /// Parameters held at a value instead of fitted, by name, e.g. `(b: 0)` for a line through the origin. Values may be quantities. Fixed parameters have no uncertainty and don't count towards the degrees of freedom. -> dictionary
  fix: (:),
  /// Ranges the fitted parameters must stay in, by name: `(k: (0, none))` for $k >= 0$, `(n: (1, 4))`, `(a: (none, 10))`. Values may be quantities. Inside, the fit is the same as without bounds; a parameter that ends up at a bound has no meaningful uncertainty. -> dictionary
  bounds: (:),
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
    fix: fix,
    bounds: bounds,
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
  /// Parameters held at a value instead of fitted, by name, e.g. `(b: 0)` for a line through the origin. Values may be quantities. Fixed parameters have no uncertainty and don't count towards the degrees of freedom. -> dictionary
  fix: (:),
  /// Ranges the fitted parameters must stay in, by name: `(k: (0, none))` for $k >= 0$, `(n: (1, 4))`, `(a: (none, 10))`. Values may be quantities. Inside, the fit is the same as without bounds; a parameter that ends up at a bound has no meaningful uncertainty. -> dictionary
  bounds: (:),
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
    fix: fix,
    bounds: bounds,
    method: method,
    float: float,
    exclude: exclude,
  )
}

/// Fit the Michaelis–Menten equation $v = (V_"max" S) / (K_M + S)$ of enzyme kinetics, also Monod growth and Langmuir adsorption.
///
/// The start values come from the Hanes–Woolf plot, so no guess is needed. $V_"max"$ gets the unit of $v$, $K_M$ the unit of $S$.
///
/// Returns a dictionary with every parameter as a zero-calc quantity (`reg.V-max`, `reg.K-M`), `r-squared`, `chi-squared` and `reduced-chi-squared` (weighted fits), `dof`, `method` and `fit` (plain floats, used by `zfit.map` and `zfit.display`).
///
/// ```example
/// #let mm = zfit.regression.michaelis-menten(
///   (0.5, 1, 2, 4, 8, 16),
///   (2.00, 3.42, 4.91, 6.80, 7.96, 8.84),
///   yerr: 0.15,
///   x-unit: "mmol L^-1",
///   y-unit: "µmol min^-1",
/// )
/// #zfit.display.equation(mm)
///
/// #lq.diagram(width: 9cm, height: 5cm, ..zfit.display.plot(mm, label: none))
/// ```
///
/// -> dictionary
#let michaelis-menten(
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
  /// Start values by parameter name, e.g. `(K-M: 2)`. The model already starts from values estimated from the shape of the data, so this is only needed for unusual data. -> dictionary
  guess: (:),
  /// Parameters held at a value instead of fitted, by name, e.g. `(b: 0)` for a line through the origin. Values may be quantities. Fixed parameters have no uncertainty and don't count towards the degrees of freedom. -> dictionary
  fix: (:),
  /// Ranges the fitted parameters must stay in, by name: `(k: (0, none))` for $k >= 0$, `(n: (1, 4))`, `(a: (none, 10))`. Values may be quantities. Inside, the fit is the same as without bounds; a parameter that ends up at a bound has no meaningful uncertainty. -> dictionary
  bounds: (:),
  /// `auto` picks from the uncertainties: ordinary least squares without, weighted least squares with `yerr`, effective variance with `xerr`. `"ordinary"` ignores all uncertainties, `"weighted"` ignores those in `x`, `"effective-variance"` needs uncertainties in `x`. -> auto | str
  method: auto,
  /// Points to leave out of the fit, e.g. where a curve levels off. They are kept in `reg.fit.excluded` and drawn lighter by `zfit.display.plot`. An x value (`5`, `zi.s(5)`), a range `(from: 40)`, `(to: 10)` or `(from: 40, to: 60)` (inclusive), a function of x like `x => x > 40` (x as a float in the unit of the regression), or an array of these. -> none | int | float | str | content | dictionary | function | array
  exclude: none,
  /// `true` returns plain floats instead of zero-calc quantities: the parameters (`reg.a`), their uncertainties in `reg.uncertainties` and the statistics. -> bool
  float: false,
) = {
  import "models.typ"
  models.regress(
    models.michaelis-menten,
    x,
    y,
    xerr,
    yerr,
    x-unit,
    y-unit,
    guess: guess,
    fix: fix,
    bounds: bounds,
    method: method,
    float: float,
    exclude: exclude,
  )
}

/// Fit a four-parameter dose–response curve (4PL, the Hill equation of pharmacology): $y = "Bottom" + ("Top" - "Bottom") / (1 + ("EC"_50 / x)^(n_H))$.
///
/// For agonists (rising curves) and inhibitors (falling curves, then $"EC"_50$ is the $"IC"_50$): Bottom is the response at low doses, Top at high doses. With `log-dose: true`, `x` are $log_10$ doses, as in GraphPad Prism's "log(agonist) vs. response", and the parameter is `log-ec50`. The start values come from the plateaus and the half-way point of the data. Doses of 0 can't be used in the linear form; leave them out, e.g. with `exclude: 0`.
///
/// Returns a dictionary with every parameter as a zero-calc quantity (`reg.bottom`, `reg.top`, `reg.ec50`, `reg.hill`), `r-squared`, `chi-squared` and `reduced-chi-squared` (weighted fits), `dof`, `method` and `fit` (plain floats, used by `zfit.map` and `zfit.display`).
///
/// ```example
/// #let dr = zfit.regression.dose-response(
///   (0.01, 0.03, 0.1, 0.3, 1, 3, 10, 30, 100),
///   (6.1, 7.6, 13.2, 26.1, 51.1, 72.5, 87.8, 90.3, 93.4),
///   x-unit: "µmol L^-1",
///   y-unit: "%",
/// )
/// #zfit.display.table(dr)
///
/// #lq.diagram(width: 9cm, height: 5cm, xscale: "log", ..zfit.display.plot(dr, label: none))
/// ```
///
/// -> dictionary
#let dose-response(
  /// The independent values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2+-0.1"`. Quantities in different units are converted to the unit of the first one. -> array
  x,
  /// The dependent values, the same kinds as `x`. -> array
  y,
  /// Whether `x` are $log_10$ doses. The midpoint is then fitted as `log-ec50`. -> bool
  log-dose: false,
  /// Uncertainties of `x`: an array, or one value for all points. `none` takes them from the values if they carry one, `0` ignores them. -> none | int | float | array
  xerr: none,
  /// Uncertainties of `y`: an array, or one value for all points. `none` takes them from the values if they carry one, `0` ignores them. -> none | int | float | array
  yerr: none,
  /// The unit of `x`: given to plain numbers, and quantities are converted to it before fitting. E.g. `zi.s`, `zi.declare("mol L^-1")` or `"mol L^-1"`. -> none | str | function | content
  x-unit: none,
  /// The unit of `y`, like `x-unit`. -> none | str | function | content
  y-unit: none,
  /// Start values by parameter name, e.g. `(ec50: 1)`. The model already starts from values estimated from the shape of the data, so this is only needed for unusual data. -> dictionary
  guess: (:),
  /// Parameters held at a value instead of fitted, by name, e.g. `(b: 0)` for a line through the origin. Values may be quantities. Fixed parameters have no uncertainty and don't count towards the degrees of freedom. -> dictionary
  fix: (:),
  /// Ranges the fitted parameters must stay in, by name: `(k: (0, none))` for $k >= 0$, `(n: (1, 4))`, `(a: (none, 10))`. Values may be quantities. Inside, the fit is the same as without bounds; a parameter that ends up at a bound has no meaningful uncertainty. -> dictionary
  bounds: (:),
  /// `auto` picks from the uncertainties: ordinary least squares without, weighted least squares with `yerr`, effective variance with `xerr`. `"ordinary"` ignores all uncertainties, `"weighted"` ignores those in `x`, `"effective-variance"` needs uncertainties in `x`. -> auto | str
  method: auto,
  /// Points to leave out of the fit, e.g. where a curve levels off. They are kept in `reg.fit.excluded` and drawn lighter by `zfit.display.plot`. An x value (`5`, `zi.s(5)`), a range `(from: 40)`, `(to: 10)` or `(from: 40, to: 60)` (inclusive), a function of x like `x => x > 40` (x as a float in the unit of the regression), or an array of these. -> none | int | float | str | content | dictionary | function | array
  exclude: none,
  /// `true` returns plain floats instead of zero-calc quantities: the parameters (`reg.a`), their uncertainties in `reg.uncertainties` and the statistics. -> bool
  float: false,
) = {
  import "models.typ"
  models.regress(
    models.dose-response(log-dose: log-dose),
    x,
    y,
    xerr,
    yerr,
    x-unit,
    y-unit,
    guess: guess,
    fix: fix,
    bounds: bounds,
    method: method,
    float: float,
    exclude: exclude,
  )
}

/// Fit a logistic curve $y = K / (1 + e^(-r (x - x_0)))$, e.g. population or bacterial growth with a carrying capacity $K$, growth rate $r$ and inflection point $x_0$.
///
/// The start values come from the logit transformation of the data. A falling curve gets a negative $r$.
///
/// Returns a dictionary with every parameter as a zero-calc quantity (`reg.K`, `reg.r`, `reg.x0`), `r-squared`, `chi-squared` and `reduced-chi-squared` (weighted fits), `dof`, `method` and `fit` (plain floats, used by `zfit.map` and `zfit.display`).
///
/// ```example
/// #let growth = zfit.regression.logistic(
///   (0, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20),
///   (0.008, 0.021, 0.054, 0.136, 0.320, 0.597, 0.869, 1.059, 1.097, 1.176, 1.201),
///   x-unit: "h",
/// )
/// #zfit.display.equation(growth)
///
/// #lq.diagram(width: 9cm, height: 5cm, ..zfit.display.plot(growth, label: none))
/// ```
///
/// -> dictionary
#let logistic(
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
  /// Start values by parameter name, e.g. `(r: 0.5)`. The model already starts from values estimated from the shape of the data, so this is only needed for unusual data. -> dictionary
  guess: (:),
  /// Parameters held at a value instead of fitted, by name, e.g. `(b: 0)` for a line through the origin. Values may be quantities. Fixed parameters have no uncertainty and don't count towards the degrees of freedom. -> dictionary
  fix: (:),
  /// Ranges the fitted parameters must stay in, by name: `(k: (0, none))` for $k >= 0$, `(n: (1, 4))`, `(a: (none, 10))`. Values may be quantities. Inside, the fit is the same as without bounds; a parameter that ends up at a bound has no meaningful uncertainty. -> dictionary
  bounds: (:),
  /// `auto` picks from the uncertainties: ordinary least squares without, weighted least squares with `yerr`, effective variance with `xerr`. `"ordinary"` ignores all uncertainties, `"weighted"` ignores those in `x`, `"effective-variance"` needs uncertainties in `x`. -> auto | str
  method: auto,
  /// Points to leave out of the fit, e.g. where a curve levels off. They are kept in `reg.fit.excluded` and drawn lighter by `zfit.display.plot`. An x value (`5`, `zi.s(5)`), a range `(from: 40)`, `(to: 10)` or `(from: 40, to: 60)` (inclusive), a function of x like `x => x > 40` (x as a float in the unit of the regression), or an array of these. -> none | int | float | str | content | dictionary | function | array
  exclude: none,
  /// `true` returns plain floats instead of zero-calc quantities: the parameters (`reg.a`), their uncertainties in `reg.uncertainties` and the statistics. -> bool
  float: false,
) = {
  import "models.typ"
  models.regress(
    models.logistic,
    x,
    y,
    xerr,
    yerr,
    x-unit,
    y-unit,
    guess: guess,
    fix: fix,
    bounds: bounds,
    method: method,
    float: float,
    exclude: exclude,
  )
}

/// Fit the modified Gompertz growth curve (Zwietering et al., 1990) $y = A exp(-exp((mu_m e) / A (lambda - x) + 1))$, the standard model for microbial growth curves of $y = ln(N / N_0)$: the asymptote $A$, the maximum specific growth rate $mu_m$ and the lag time $lambda$.
///
/// The start values come from the steepest rise of the data.
///
/// Returns a dictionary with every parameter as a zero-calc quantity (`reg.A`, `reg.mu`, `reg.lambda`), `r-squared`, `chi-squared` and `reduced-chi-squared` (weighted fits), `dof`, `method` and `fit` (plain floats, used by `zfit.map` and `zfit.display`).
///
/// ```example
/// #let growth = zfit.regression.gompertz(
///   (0, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24),
///   (0.00, 0.12, 0.90, 2.30, 3.81, 4.63, 5.25, 5.83, 5.60, 6.02, 6.00, 5.95, 6.05),
///   x-unit: "h",
/// )
/// #zfit.display.table(growth)
///
/// #lq.diagram(width: 9cm, height: 5cm, ..zfit.display.plot(growth, label: none))
/// ```
///
/// -> dictionary
#let gompertz(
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
  /// Start values by parameter name, e.g. `(lambda: 3)`. The model already starts from values estimated from the shape of the data, so this is only needed for unusual data. -> dictionary
  guess: (:),
  /// Parameters held at a value instead of fitted, by name, e.g. `(b: 0)` for a line through the origin. Values may be quantities. Fixed parameters have no uncertainty and don't count towards the degrees of freedom. -> dictionary
  fix: (:),
  /// Ranges the fitted parameters must stay in, by name: `(k: (0, none))` for $k >= 0$, `(n: (1, 4))`, `(a: (none, 10))`. Values may be quantities. Inside, the fit is the same as without bounds; a parameter that ends up at a bound has no meaningful uncertainty. -> dictionary
  bounds: (:),
  /// `auto` picks from the uncertainties: ordinary least squares without, weighted least squares with `yerr`, effective variance with `xerr`. `"ordinary"` ignores all uncertainties, `"weighted"` ignores those in `x`, `"effective-variance"` needs uncertainties in `x`. -> auto | str
  method: auto,
  /// Points to leave out of the fit, e.g. where a curve levels off. They are kept in `reg.fit.excluded` and drawn lighter by `zfit.display.plot`. An x value (`5`, `zi.s(5)`), a range `(from: 40)`, `(to: 10)` or `(from: 40, to: 60)` (inclusive), a function of x like `x => x > 40` (x as a float in the unit of the regression), or an array of these. -> none | int | float | str | content | dictionary | function | array
  exclude: none,
  /// `true` returns plain floats instead of zero-calc quantities: the parameters (`reg.a`), their uncertainties in `reg.uncertainties` and the statistics. -> bool
  float: false,
) = {
  import "models.typ"
  models.regress(
    models.gompertz,
    x,
    y,
    xerr,
    yerr,
    x-unit,
    y-unit,
    guess: guess,
    fix: fix,
    bounds: bounds,
    method: method,
    float: float,
    exclude: exclude,
  )
}

/// Fit a Gaussian peak $y = A e^(-(x - mu)^2 / (2 sigma^2))$, with `offset: true` plus a baseline $y_0$, e.g. a spectral or chromatographic peak.
///
/// The start values come from the highest (or, for a dip, the lowest) point and the width at half height. The full width at half maximum is $2 sqrt(2 ln 2) sigma approx 2.355 sigma$, e.g. `zfit.derive(reg, p => zcalc.mul(2.3548, p.sigma))`.
///
/// Returns a dictionary with every parameter as a zero-calc quantity (`reg.A`, `reg.mu`, `reg.sigma`, `reg.y0`), `r-squared`, `chi-squared` and `reduced-chi-squared` (weighted fits), `dof`, `method` and `fit` (plain floats, used by `zfit.map` and `zfit.display`).
///
/// ```example
/// #let peak = zfit.regression.gaussian(
///   (440, 448, 456, 464, 472, 480, 488, 496, 504, 512, 520, 528, 536, 544, 552, 560),
///   (0.060, 0.079, 0.121, 0.206, 0.346, 0.525, 0.718, 0.821, 0.852, 0.691, 0.524, 0.344, 0.200, 0.126, 0.074, 0.059),
///   x-unit: "nm",
///   offset: true,
/// )
/// #zfit.display.equation(peak)
///
/// #lq.diagram(width: 9cm, height: 5cm, ..zfit.display.plot(peak, label: none))
/// ```
///
/// -> dictionary
#let gaussian(
  /// The independent values: an array of floats, zero numbers or quantities, zero-calc results or strings like `"1.2+-0.1"`. Quantities in different units are converted to the unit of the first one. -> array
  x,
  /// The dependent values, the same kinds as `x`. -> array
  y,
  /// Whether to fit a constant baseline $y_0$ too. -> bool
  offset: false,
  /// Uncertainties of `x`: an array, or one value for all points. `none` takes them from the values if they carry one, `0` ignores them. -> none | int | float | array
  xerr: none,
  /// Uncertainties of `y`: an array, or one value for all points. `none` takes them from the values if they carry one, `0` ignores them. -> none | int | float | array
  yerr: none,
  /// The unit of `x`: given to plain numbers, and quantities are converted to it before fitting. E.g. `zi.s`, `zi.declare("mol L^-1")` or `"mol L^-1"`. -> none | str | function | content
  x-unit: none,
  /// The unit of `y`, like `x-unit`. -> none | str | function | content
  y-unit: none,
  /// Start values by parameter name, e.g. `(mu: 500)`. The model already starts from values estimated from the shape of the data, so this is only needed for unusual data. -> dictionary
  guess: (:),
  /// Parameters held at a value instead of fitted, by name, e.g. `(b: 0)` for a line through the origin. Values may be quantities. Fixed parameters have no uncertainty and don't count towards the degrees of freedom. -> dictionary
  fix: (:),
  /// Ranges the fitted parameters must stay in, by name: `(k: (0, none))` for $k >= 0$, `(n: (1, 4))`, `(a: (none, 10))`. Values may be quantities. Inside, the fit is the same as without bounds; a parameter that ends up at a bound has no meaningful uncertainty. -> dictionary
  bounds: (:),
  /// `auto` picks from the uncertainties: ordinary least squares without, weighted least squares with `yerr`, effective variance with `xerr`. `"ordinary"` ignores all uncertainties, `"weighted"` ignores those in `x`, `"effective-variance"` needs uncertainties in `x`. -> auto | str
  method: auto,
  /// Points to leave out of the fit, e.g. where a curve levels off. They are kept in `reg.fit.excluded` and drawn lighter by `zfit.display.plot`. An x value (`5`, `zi.s(5)`), a range `(from: 40)`, `(to: 10)` or `(from: 40, to: 60)` (inclusive), a function of x like `x => x > 40` (x as a float in the unit of the regression), or an array of these. -> none | int | float | str | content | dictionary | function | array
  exclude: none,
  /// `true` returns plain floats instead of zero-calc quantities: the parameters (`reg.a`), their uncertainties in `reg.uncertainties` and the statistics. -> bool
  float: false,
) = {
  import "models.typ"
  models.regress(
    models.gaussian(offset: offset),
    x,
    y,
    xerr,
    yerr,
    x-unit,
    y-unit,
    guess: guess,
    fix: fix,
    bounds: bounds,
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
  /// Parameters held at a value instead of fitted, by name, e.g. `(b: 0)` for a line through the origin. Values may be quantities. Fixed parameters have no uncertainty and don't count towards the degrees of freedom. -> dictionary
  fix: (:),
  /// Ranges the fitted parameters must stay in, by name: `(k: (0, none))` for $k >= 0$, `(n: (1, 4))`, `(a: (none, 10))`. Values may be quantities. Inside, the fit is the same as without bounds; a parameter that ends up at a bound has no meaningful uncertainty. -> dictionary
  bounds: (:),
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
    fix: fix,
    bounds: bounds,
    method: method,
    float: float,
    exclude: exclude,
    max-iterations: max-iterations,
    tolerance: tolerance,
  )
}
