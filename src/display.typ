/// Show a regression as its equation with the fitted values filled in, e.g. $y = (2.50 plus.minus 0.03) x + (1.2 plus.minus 0.1)$.
///
/// The parameters are zero-calc quantities, so all zero options apply: pass them as further arguments to change the rounding, the exponent and so on, for every parameter at once.
///
/// ```example
/// #let reg = zfit.regression.linear(
///   (0, 1, 2, 3, 4, 5),
///   (1.1, 3.4, 5.6, 8.1, 10.3, 12.4),
///   x-unit: "s",
///   y-unit: "m",
/// )
/// #zfit.display.equation(reg) \
/// #zfit.display.equation(reg, x: $t$, y: $s$, r-squared: false) \
/// #zfit.display.equation(reg, show-error: false, show-units: false) \
/// #zfit.display.equation(reg, round: (uncertainty-precision: 1)) \
/// #zfit.display.equation(reg, uncertainty-mode: "compact")
/// ```
///
/// -> content
#let equation(
  /// The result of a regression, e.g. from `zfit.regression.linear`. -> dictionary
  regression,
  /// The symbol for the independent variable. `auto` uses $x$, or the variable of a custom model. -> auto | content
  x: auto,
  /// The symbol for the dependent variable. `auto` uses $y$, or the left side of a custom model. -> auto | content
  y: auto,
  /// Whether to append the coefficient of determination $R^2$. -> bool
  r-squared: true,
  /// Whether to show the uncertainties of the parameters. Without, the values are rounded as they would be with their uncertainty. -> bool
  show-error: false,
  /// Whether to show the units of the parameters. -> bool
  show-units: true,
  /// Options for zero, applied to every parameter: `round` (merged into the default of 2 significant figures for the uncertainty, the value follows it), `exponent`, `uncertainty-mode`, `decimal-separator`, ... -> any
  ..args,
) = {
  import "utility.typ"
  let fit = regression.fit
  let x = if x == auto { fit.x-label } else { x }
  let y = if y == auto { fit.y-label } else { y }
  let quantity(value, error, unit) = utility.parameter-quantity(
    value,
    error,
    unit,
    show-error: show-error,
    show-units: show-units,
    ..args,
  )
  let term(name, lead) = {
    let value = fit.values.at(name)
    let error = fit.errors.at(name)
    let unit = if show-units { fit.units.at(name) }
    let shown = if lead { value } else { calc.abs(value) }
    let q = quantity(shown, error, unit)
    let error = if show-error { utility.shown-uncertainty(value, error) }
    if error != none and unit == none and utility.display-exponent(shown, error) == 0 { q = $(#q)$ }
    if lead { q } else if value < 0 { $- #q$ } else { $+ #q$ }
  }
  let body = if fit.equation != none {
    (fit.equation)(term, x, y)
  } else {
    let values = fit.names.map(n => {
      $#fit.labels.at(n) = #quantity(fit.values.at(n), fit.errors.at(n), fit.units.at(n))$
    })
    [#(fit.symbolic)(x, y), #values.join([, ])]
  }
  if r-squared { body + [; $R^2 = #utility.statistic(fit.r-squared)$] } else { body }
}

/// Show a regression or a summary as a table: the fitted parameters and the goodness of fit, or the statistics of `zfit.summary`.
///
/// For a regression, the table lists every parameter with its uncertainty and unit, $R^2$, the reduced $chi^2$ for weighted fits and the method; the degrees of freedom with `omit-dof: false`. Each row except the parameters can be left out.
///
/// For a summary, it lists each statistic of the dictionary, in the order of `zfit.summary`, rounded like `zfit.summary` rounds them. Remove entries from the dictionary to leave rows out; the mode is left out when no value repeats. Summaries with `float: true` work too.
///
/// The text follows the language of the document (`set text(lang: "de")`), for English, German, French, Spanish, Italian, Portuguese, Dutch, Russian, Chinese, Japanese, Hindi and Arabic.
///
/// ```example
/// #let reg = zfit.regression.exponential(
///   (0, 1, 2, 3, 4),
///   (5.1, 3.0, 1.9, 1.1, 0.68),
///   yerr: 0.1,
/// )
/// #zfit.display.table(reg, stroke: 0.5pt, omit-dof: false) \
/// #zfit.display.table(
///   reg,
///   values: (show-error: false, round: (mode: "figures", precision: 2)),
///   r-squared: (round: (precision: 2)),
/// )
/// ```
///
/// ```example
/// #let s = zfit.summary((12.1, 12.4, 11.9, 12.2, 12.4).map(zi.cm))
/// #let _ = s.remove("mode")
/// #set text(lang: "de")
/// #zfit.display.table(s)
/// ```
///
/// -> content
#let table(
  /// The result of a regression, e.g. from `zfit.regression.linear`, or of `zfit.summary`. -> dictionary
  result,
  /// Whether to leave out $R^2$ (regressions). -> bool
  omit-r-squared: false,
  /// Whether to leave out the degrees of freedom (regressions). -> bool
  omit-dof: true,
  /// Whether to leave out the method (regressions). -> bool
  omit-method: false,
  /// Options for the values: the parameters of a regression or the statistics of a summary. Like the further arguments of `zfit.display.equation`: `show-error`, `show-units`, `round`, `exponent`, ... -> dictionary
  values: (:),
  /// Options for zero's `num` for $R^2$, e.g. `(round: (precision: 3))`. The default is 4 decimal places. -> dictionary
  r-squared: (:),
  /// Arguments for Typst's `table`, e.g. `stroke`, `fill` or `inset`. -> any
  ..args,
) = {
  import "utility.typ"
  import "locale.typ"
  import "lib/zero/src/zero.typ": nonum, ztable
  utility.assert-type(values, dictionary, "values", expected: "a dictionary of options")
  utility.assert-type(r-squared, dictionary, "r-squared", expected: "a dictionary of options for zero's num")
  let statistics = (
    "n",
    "average",
    "median",
    "mode",
    "min",
    "max",
    "variance",
    "std",
    "standard-error",
    "percentile-25",
    "percentile-75",
    "percentile-95",
  )
  let is-summary = (
    type(result) == dictionary and result.len() > 0 and result.keys().all(k => k in statistics)
  )
  assert(
    is-summary or (type(result) == dictionary and "fit" in result),
    message: "zero-fit: display.table needs the result of a regression or of zfit.summary, got " + repr(result),
  )
  let make-table(header, rows) = ztable(
    format: (none, auto),
    columns: 2,
    align: (left, right),
    stroke: 0.5pt,
    ..args,
    ..header,
    ..rows,
  )

  if is-summary {
    // each statistic keeps its own rounding; a summary of floats gets the rounding of `zfit.summary`
    let (user-round, options) = utility.round-option(arguments(..values))
    let error = result.at("standard-error", default: none)
    let error = if error != none { utility.read-value(error).float }
    let cell(key, value) = if value == none { nonum[–] } else {
      let v = utility.read-value(value)
      let stored = if v.data != none { v.data.at("round", default: none) }
      let round = if stored != none { stored } else if key in ("variance", "std", "standard-error") {
        utility.spread-round
      } else if key in ("n", "average") { (:) } else { utility.position-round(v.float, error) }
      utility.parameter-quantity(v.float, v.uncertainty, v.unit, ..options, round: round + user-round)
    }
    // with no repeated value every value is a mode, which says nothing
    let n = result.at("n", default: none)
    let no-mode = "mode" in result and n != none and n > 1 and result.mode.len() == n
    return context {
      let rows = statistics
        .filter(key => key in result and not (key == "mode" and no-mode))
        .map(key => {
          let value = result.at(key)
          let label = if key.starts-with("percentile-") {
            [#locale.term("percentile") #key.trim("percentile-", at: start) %]
          } else { locale.term(key) }
          let shown = if key == "n" { nonum[#value] } else if key == "mode" {
            let modes = value.map(v => cell(key, v))
            if modes.len() == 1 { modes.first() } else { nonum(modes.join(", ")) }
          } else { cell(key, value) }
          (label, shown)
        })
        .flatten()
      make-table((), rows)
    }
  }

  let fit = result.fit
  let rows = fit
    .names
    .map(n => (
      fit.labels.at(n),
      utility.parameter-quantity(fit.values.at(n), fit.errors.at(n), fit.units.at(n), ..values),
    ))
    .flatten()
  if not omit-r-squared {
    rows += ($R^2$, nonum(utility.statistic(fit.r-squared, ..r-squared)))
  }
  if fit.reduced-chi-squared != none {
    rows += ($chi^2 slash nu$, nonum(utility.statistic(fit.reduced-chi-squared)))
  }
  context {
    let rows = rows
    if not omit-dof {
      rows += (locale.term("dof"), nonum([#result.dof]))
    }
    if not omit-method {
      rows += (locale.term("method"), locale.method(result.method))
    }
    make-table(
      (std.table.header(std.table.cell(colspan: 2, align: center, (fit.symbolic)(fit.x-label, fit.y-label))),),
      rows,
    )
  }
}

/// Plot a regression with lilaq: the data as points with error bars and the fitted model as a line, to spread into `lq.diagram`.
///
/// Returns an array of lilaq plot objects, so several regressions can share one diagram: `lq.diagram(..zfit.display.plot(a), ..zfit.display.plot(b))`.
///
/// ```example
/// #let reg = zfit.regression.exponential(
///   (0, 1, 2, 3, 4, 5),
///   (5.1, 3.0, 1.9, 1.1, 0.68, 0.43),
/// )
/// #lq.diagram(
///   width: 9cm,
///   height: 6cm,
///   legend: (position: bottom + left),
///   ..zfit.display.plot(reg, info-table: (position: top + right)),
/// )
/// ```
///
/// Arguments after the regression go to both plots, `data` and `line` to one of them:
///
/// ```example
/// #let xs = (1, 2, 3, 4, 5, 6)
/// #let fast = zfit.regression.linear(xs, (2.1, 4.2, 5.8, 8.1, 9.9, 12.2))
/// #let slow = zfit.regression.linear(xs, (1.0, 2.1, 2.9, 4.2, 5.0, 6.1))
/// #lq.diagram(
///   width: 9cm,
///   legend: (position: top + left),
///   ..zfit.display.plot(fast, color: red),
///   ..zfit.display.plot(slow, color: blue, line: (stroke: (dash: "dashed"))),
/// )
/// ```
///
/// Points left out of the fit with `exclude` are drawn in a lighter shade:
///
/// ```example
/// #let reg = zfit.regression.linear(
///   (0, 1, 2, 3, 4, 5, 6, 7),
///   (0.02, 0.21, 0.39, 0.62, 0.79, 0.93, 0.98, 1.01),
///   exclude: (from: 5),
/// )
/// #lq.diagram(width: 9cm, legend: (position: bottom + right), ..zfit.display.plot(reg))
/// ```
///
/// -> array
#let plot(
  /// The result of a regression, e.g. from `zfit.regression.linear`. -> dictionary
  regression,
  /// The legend entry of the line. `auto` uses `zfit.display.equation(regression)`, a dictionary passes its entries to `zfit.display.equation`, e.g. `(r-squared: false, show-units: false)`, and `none` leaves it out. -> auto | none | content | dictionary
  label: auto,
  /// The x range of the line, e.g. `(0, 10)`. `auto` covers all data points, the excluded ones too, and 5% of that range on each side. Values may be quantities. -> auto | array
  domain: auto,
  /// How many points of the model the line is drawn through. -> int
  samples: 100,
  /// Arguments for the data points only (`lq.plot` without a line), e.g. `(mark: "x", label: [data])`. The uncertainties of the regression are shown as error bars; `(xerr: none, yerr: none)` hides them. -> dictionary
  data: (:),
  /// Arguments for the line of the model only (`lq.plot`), e.g. `(stroke: 2pt)`. -> dictionary
  line: (:),
  /// Arguments for the points left out of the fit (`exclude` of the regressions), e.g. `(mark: "x")`. Without a `color`, they are drawn in a lighter shade of the data points. -> dictionary
  excluded: (:),
  /// Whether to draw the data points that were used for the fit. -> bool
  show-data: true,
  /// Whether to draw the points left out of the fit. -> bool
  show-excluded: true,
  /// A table of the fitted values (`zfit.display.table`) inside the diagram. `none` for no table, or a dictionary with the keys `position` (an alignment, default `top + left`) and `args` (arguments for `zfit.display.table`, default `(fill: white, inset: 3pt)`). The table is set in 80% of the text size. -> none | dictionary
  info-table: none,
  /// Arguments for both plots, e.g. `color`. -> any
  ..args,
) = {
  import "@preview/lilaq:0.6.0" as lq
  import "map.typ": map
  import "utility.typ"
  utility.assert-regression(regression, "display.plot")
  assert(args.pos().len() == 0, message: "zero-fit: display.plot takes one positional argument, the regression.")
  for (name, value) in (data: data, line: line, excluded: excluded) {
    utility.assert-type(value, dictionary, name, expected: "a dictionary of arguments for lq.plot")
  }
  utility.assert-type(show-data, bool, "show-data", expected: "true or false")
  utility.assert-type(show-excluded, bool, "show-excluded", expected: "true or false")
  let fit = regression.fit
  let label = if label == auto { equation(regression, show-error: false) } else if type(label) == dictionary {
    equation(regression, ..label)
  } else { label }
  let shared = args.named()
  let points(d, extra) = lq.plot(
    d.x,
    d.y,
    ..(xerr: d.at("xerr", default: none), yerr: d.at("yerr", default: none), stroke: none) + shared + extra,
  )
  let plots = ()
  let left-out = fit.at("excluded", default: none)
  let lighten = 33%
  if show-excluded and left-out != none and left-out.x.len() > 0 {
    let base = (shared + data).at("color", default: auto)
    let light = if type(base) == color { (color: base.lighten(lighten)) } else { (:) }
    let excluded-plot = points(left-out, data + (label: none) + light + excluded)
    if "color" not in light + excluded {
      // no color given: take the cycle color of the data points and lighten it
      // (lilaq keeps the cycle color in `circle.fill`)
      let render = excluded-plot.plot
      excluded-plot.plot = (plot, transform) => context {
        set circle(fill: circle.fill.lighten(lighten))
        render(plot, transform)
      }
    }
    // drawn first and outside the cycle, so it shares the color of the data points
    excluded-plot.ignores-cycle = true
    plots.push(excluded-plot)
  }
  if show-data { plots.push(points(fit.data, data)) }
  let domain = if domain != auto { domain } else {
    let xs = fit.data.x + if left-out != none { left-out.x } else { () }
    let (lo, hi) = (calc.min(..xs), calc.max(..xs))
    let margin = 0.05 * (hi - lo)
    (lo - margin, hi + margin)
  }
  plots.push(lq.plot(
    ..map(regression, domain: domain, samples: samples, float: true),
    ..(mark: none, label: label) + shared + line,
  ))
  if info-table != none {
    assert(
      type(info-table) == dictionary and info-table.keys().all(k => k in ("position", "args")),
      message: "zero-fit: `info-table` must be none or a dictionary with `position` and `args`, got "
        + repr(info-table),
    )
    let position = info-table.at("position", default: top + left)
    assert(
      type(position) == alignment,
      message: "zero-fit: the `position` of the info table must be an alignment like top + left, got " + repr(position),
    )
    let horizontal = if position.x == left { 0% } else if position.x == right { 100% } else { 50% }
    let vertical = if position.y == top { 0% } else if position.y == bottom { 100% } else { 50% }
    let align = (
      (if position.x == none { center } else { position.x }) + (if position.y == none { horizon } else { position.y })
    )
    let body = table(regression, ..((fill: white, inset: 3pt) + info-table.at("args", default: (:))))
    plots.push(lq.place(horizontal, vertical, align: align, pad(0.5em, text(0.8em, body))))
  }
  plots
}
