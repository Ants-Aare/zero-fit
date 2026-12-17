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
  /// The symbol for the dependent variable. `auto` uses $y$, or the left side of a custom model. For a derivative from `zfit.derive`, the symbol gets its primes: `y: $h$` shows $h'$. -> auto | content
  y: auto,
  /// Whether to append the coefficient of determination $R^2$. -> bool
  r-squared: true,
  /// Whether to show the uncertainties of the parameters. Without, the values are rounded as they would be with their uncertainty. `auto`: only with `confidence`. -> auto | bool
  show-error: auto,
  /// Whether to show the units of the parameters. -> bool
  show-units: true,
  /// Show the uncertainties as a confidence interval instead of the standard uncertainty: a level like `95%` (Student's $t$ with the degrees of freedom of the fit), `(level: 95%, distribution: "normal")`, a coverage factor `(k: 2)` or `(sigma: 3)`. -> none | ratio | dictionary
  confidence: none,
  /// Options for zero, applied to every parameter: `round` (merged into the default of 2 significant figures for the uncertainty, the value follows it), `exponent`, `uncertainty-mode`, `decimal-separator`, ... -> any
  ..args,
) = {
  import "utility.typ"
  import "confidence.typ" as intervals
  let show-error = if show-error == auto { confidence != none } else { show-error }
  let fit = regression.fit
  let factor = intervals.factor(confidence, regression.dof)
  let expanded(name) = {
    let error = fit.errors.at(name)
    if error != none { factor * error }
  }
  let x = if x == auto { fit.x-label } else { x }
  // a derivative gives the symbol its primes: y: $h$ shows h′
  let y = if y == auto { fit.y-label } else { utility.prime(y, fit.at("order", default: 0)) }
  let fixed = fit.at("fixed", default: ())
  let quantity(name, value, error, unit) = utility.parameter-quantity(
    value,
    error,
    unit,
    show-error: show-error,
    show-units: show-units,
    constant: name in fixed,
    ..args,
  )
  let term(name, lead) = {
    let value = fit.values.at(name)
    let error = expanded(name)
    let unit = if show-units { fit.units.at(name) }
    let shown = if lead { value } else { calc.abs(value) }
    let q = quantity(name, shown, error, unit)
    let error = if show-error { utility.shown-uncertainty(value, error) }
    if error != none and unit == none and utility.display-exponent(shown, error) == 0 { q = $(#q)$ }
    if lead { q } else if value < 0 { $- #q$ } else { $+ #q$ }
  }
  let body = if fit.equation != none {
    (fit.equation)(term, x, y)
  } else {
    let values = fit.names.map(n => {
      $#fit.labels.at(n) = #quantity(n, fit.values.at(n), expanded(n), fit.units.at(n))$
    })
    [#(fit.symbolic)(x, y), #values.join([, ])]
  }
  // a regression from known parameters has an R² only if it was given
  if r-squared and fit.r-squared != none { body + [; $R^2 = #utility.statistic(fit.r-squared)$] } else { body }
}

/// Show a regression or a summary as a table: the fitted parameters and the goodness of fit, or the statistics of `zfit.summary`.
///
/// For a regression, the table lists every parameter with its uncertainty and unit, $R^2$, the reduced $chi^2$ for weighted fits and the method; the degrees of freedom with `omit-dof: false`. Each row except the parameters can be left out.
///
/// For a summary, it lists each statistic of the dictionary, in the order of `zfit.summary`, rounded like `zfit.summary` rounds them. Remove entries from the dictionary to leave rows out; the mode is left out when no value repeats (it is `none`). Summaries with `float: true` work too.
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
  /// Show the uncertainties as a confidence interval instead of the standard uncertainty, with a row saying which: a level like `95%` (Student's $t$ with the degrees of freedom of the fit, or $n - 1$ for the mean of a summary), `(level: 95%, distribution: "normal")`, a coverage factor `(k: 2)` or `(sigma: 3)`. -> none | ratio | dictionary
  confidence: none,
  /// Arguments for Typst's `table`, e.g. `stroke`, `fill` or `inset`. -> any
  ..args,
) = {
  import "utility.typ"
  import "locale.typ"
  import "confidence.typ" as intervals
  import "lib/zero/src/zero.typ": nonum, num, ztable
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
  let is-test = type(result) == dictionary and "test" in result and "statistic" in result
  assert(
    is-summary or is-test or (type(result) == dictionary and "fit" in result),
    message: "zero-fit: display.table needs the result of a regression, of zfit.summary or of a zfit.test, got "
      + repr(result),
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

  if is-test {
    assert(
      confidence == none,
      message: "zero-fit: the level of a test is set with the `confidence` of the test, not of display.table.",
    )
    let (user-round, options) = utility.round-option(arguments(..values))
    let quantity(value, e: auto) = if value == none { nonum[–] } else {
      let v = utility.read-value(value)
      let stored = if v.data != none { v.data.at("round", default: none) }
      let round = if stored != none { stored } else { (:) }
      utility.parameter-quantity(v.float, v.uncertainty, v.unit, e: e, ..options, round: round + user-round)
    }
    let number(value) = nonum(utility.statistic(value))
    let kind = result.test
    return context {
      let term = locale.term
      let name = if kind == "t" { term("t-" + result.method) } else if (
        kind == "f"
      ) { term("f-test") } else { term(kind) }
      let symbol = (t: $t$, f: $F$, anova: $F$, grubbs: $G$, dixon: $Q$).at(kind)
      let rows = ()
      if kind == "t" {
        let estimate = (one-sample: "average", paired: "mean-difference").at(result.method, default: "difference")
        if result.means.len() == 2 {
          rows += result.means.enumerate().map(((i, m)) => ([#term("average") (#(i + 1))], quantity(m))).flatten()
        }
        rows += (term(estimate), quantity(result.estimate))
      }
      if kind == "f" { rows += (term("variance-ratio"), quantity(result.estimate)) }
      if kind in ("t", "f") {
        let (lo, hi) = result.interval
        // the bounds in the power of ten of the estimate
        let estimate = utility.read-value(result.estimate)
        let e = utility.display-exponent(estimate.float, estimate.uncertainty)
        let side(v, infinite) = if v == none { infinite } else { quantity(v, e: e) }
        rows += (
          [#num(result.level / 1%, round: (precision: none)) % #term("confidence-interval")],
          nonum[$[$#side(lo, $-infinity$), #side(hi, $infinity$)$]$],
        )
        let target = if kind == "f" { $1$ } else if result.mu == none { $0$ } else { quantity(result.mu) }
        let parameter = if kind == "f" { $sigma_1^2 slash sigma_2^2$ } else if result.method == "one-sample" {
          $mu$
        } else if result.method == "paired" { $mu_"d"$ } else { $mu_1 - mu_2$ }
        let relation = (two-sided: $!=$, less: $<$, greater: $>$).at(result.alternative)
        rows += (term("alternative"), nonum[$#parameter #relation$ #target])
      }
      if kind == "anova" {
        rows += result.means.enumerate().map(((i, m)) => ([#term("group") #(i + 1)], quantity(m))).flatten()
      }
      if kind in ("grubbs", "dixon") { rows += (term("suspect"), quantity(result.suspect)) }
      rows += ([#term("statistic") #symbol], number(result.statistic))
      if "dof" in result {
        let dof(v) = if type(v) == int { str(v) } else { utility.statistic(v, round: (precision: 2)) }
        rows += (term("dof"), nonum(if type(result.dof) == array { result.dof.map(dof).join(", ") } else { dof(result.dof) }))
      }
      if "critical" in result { rows += (term("critical-value"), number(result.critical)) }
      if result.p != none {
        rows += (
          term("p-value"),
          nonum(if result.p < 1e-4 { [< #utility.statistic(1e-4)] } else { utility.statistic(result.p) }),
        )
      }
      let verdict = if "outlier" in result {
        if result.outlier { term("outlier") } else { term("no-outlier") }
      } else if result.significant { term("significant") } else { term("not-significant") }
      rows += (term("result"), nonum(verdict))
      make-table((std.table.header(std.table.cell(colspan: 2, align: center, name)),), rows)
    }
  }

  if is-summary {
    // each statistic keeps its own rounding; a summary of floats gets the rounding of `zfit.summary`
    let (user-round, options) = utility.round-option(arguments(..values))
    let error = result.at("standard-error", default: none)
    let error = if error != none { utility.read-value(error).float }
    let n = result.at("n", default: none)
    assert(
      confidence == none or n != none,
      message: "zero-fit: a confidence interval for a summary needs its `n`, the number of values.",
    )
    let dof = if n != none { n - 1 }
    let factor = if confidence == none or "average" not in result or n < 2 { 1 } else { intervals.factor(confidence, dof) }
    let cell(key, value) = if value == none { nonum[–] } else {
      let v = utility.read-value(value)
      let stored = if v.data != none { v.data.at("round", default: none) }
      let round = if stored != none { stored } else if key in ("variance", "std", "standard-error") {
        utility.spread-round
      } else if key in ("n", "average") { (:) } else { utility.position-round(v.float, error) }
      let uncertainty = if key == "average" and v.uncertainty != none { factor * v.uncertainty } else { v.uncertainty }
      utility.parameter-quantity(v.float, uncertainty, v.unit, ..options, round: round + user-round)
    }
    let no-mode = "mode" in result and result.mode == none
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
      if confidence != none and "average" in result and n >= 2 {
        rows += (locale.term("uncertainty"), nonum(intervals.describe(confidence, dof)))
      }
      make-table((), rows)
    }
  }

  let fit = result.fit
  let factor = intervals.factor(confidence, result.dof)
  let fixed = fit.at("fixed", default: ())
  let rows = fit
    .names
    .map(n => (
      if n in fixed { context [#fit.labels.at(n) #text(0.85em)[(#locale.term("fixed"))]] } else { fit.labels.at(n) },
      utility.parameter-quantity(
        fit.values.at(n),
        if fit.errors.at(n) != none { factor * fit.errors.at(n) },
        fit.units.at(n),
        constant: n in fixed,
        ..values,
      ),
    ))
    .flatten()
  if not omit-r-squared and fit.r-squared != none {
    rows += ($R^2$, nonum(utility.statistic(fit.r-squared, ..r-squared)))
  }
  if fit.reduced-chi-squared != none {
    rows += ($chi^2 slash nu$, nonum(utility.statistic(fit.reduced-chi-squared)))
  }
  context {
    let rows = rows
    if not omit-dof and result.dof != none {
      rows += (locale.term("dof"), nonum([#result.dof]))
    }
    if not omit-method and result.method != none {
      rows += (locale.term("method"), locale.method(result.method))
    }
    if confidence != none {
      rows += (locale.term("uncertainty"), nonum(intervals.describe(confidence, result.dof)))
    }
    make-table(
      (std.table.header(std.table.cell(colspan: 2, align: center, (fit.symbolic)(fit.x-label, fit.y-label))),),
      rows,
    )
  }
}

/// Report a statistical test inline, e.g. $t(4) = 2.45$, $p = 0.035$.
///
/// The statistic with its degrees of freedom and the p-value; for the outlier tests the statistic, its critical value and, for Grubbs's test, the p-value. Values of $p$ below 0.001 are shown as $p < 0.001$.
///
/// ```example
/// #let a = (0.412, 0.398, 0.425, 0.405, 0.418)
/// #let b = (0.436, 0.429, 0.452, 0.426, 0.441)
/// #zfit.display.test(zfit.test.t(a, b)) \
/// #zfit.display.test(zfit.test.t(a, b, paired: true)) \
/// #zfit.display.test(zfit.test.anova(a, b, (0.41, 0.43, 0.42))) \
/// #zfit.display.test(zfit.test.grubbs((10.1, 10.3, 9.9, 10.2, 10.0, 11.4)))
/// ```
///
/// -> content
#let test(
  /// The result of a test from `zfit.test`. -> dictionary
  result,
  /// The decimal places of the statistic and the degrees of freedom. -> int
  digits: 2,
  /// The decimal places of the p-value; smaller values are shown as $p < 10^(-"digits")$. -> int
  p-digits: 3,
) = {
  import "utility.typ"
  import "lib/zero/src/zero.typ": num
  assert(
    type(result) == dictionary and "test" in result and "statistic" in result,
    message: "zero-fit: display.test needs the result of a zfit.test, got " + repr(result),
  )
  utility.assert-type(digits, int, "digits", expected: "a number of decimal places")
  utility.assert-type(p-digits, int, "p-digits", expected: "a number of decimal places")
  let places(v, n) = num(v, round: (mode: "places", precision: n, pad: true))
  let dof(v) = if type(v) == int { str(v) } else { places(v, digits) }
  let symbol = (t: $t$, f: $F$, anova: $F$, grubbs: $G$, dixon: $Q$).at(result.test)
  let statistic = places(result.statistic, digits)
  let parts = if "dof" in result {
    let d = if type(result.dof) == array { result.dof.map(dof).join(", ") } else { dof(result.dof) }
    ($#symbol (#d) = #statistic$,)
  } else {
    ($#symbol = #statistic$, $#symbol _"crit" = #places(result.critical, digits)$)
  }
  if result.p != none {
    let limit = calc.pow(10.0, -p-digits)
    parts.push(if result.p < limit { $p < #places(limit, p-digits)$ } else { $p = #places(result.p, p-digits)$ })
  }
  parts.join(", ")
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
  /// The x range of the line, e.g. `(0, 10)`. `auto` covers all data points, the excluded ones too, and 5% of that range on each side. When the x values are positive and span two decades or more (e.g. doses for a log axis), the line is sampled evenly on a log scale. Values may be quantities. -> auto | array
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
  /// Bands around the fitted curve: `"confidence"`, where the true curve lies, or `"prediction"`, where a new measurement would fall (from the uncertainties of the data, or the scatter of the residuals for a fit without uncertainties). A dictionary sets the level and the look: `(kind: "prediction", confidence: 99%, fill: red.transparentize(80%), label: [99 % prediction band])`; `confidence` takes the same values as in `zfit.display.table` (default `95%` with Student's $t$), the other entries go to `lq.fill-between`. An array draws several bands. -> none | str | dictionary | array
  band: none,
  /// A table of the fitted values (`zfit.display.table`) inside the diagram. `none` for no table, or a dictionary with the keys `position` (an alignment, default `top + left`) and `args` (arguments for `zfit.display.table`, default `(fill: white, inset: 3pt)`). The table is set in 80% of the text size. -> none | dictionary
  info-table: none,
  /// Arguments for both plots, e.g. `color`. -> any
  ..args,
) = {
  import "@preview/lilaq:0.6.0" as lq
  import "map.typ": map, propagate
  import "utility.typ"
  import "confidence.typ" as intervals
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
  // a regression from known parameters has no data: only the curve, over its domain
  let has-data = fit.data.x.len() > 0
  if show-data and has-data { plots.push(points(fit.data, data)) }
  let domain = if domain == auto and not has-data {
    assert(
      fit.x-range != none,
      message: "zero-fit: a regression without data needs a `domain` to plot, in display.plot or in zfit.regression.known.",
    )
    fit.x-range
  } else { domain }
  let domain-given = domain != auto
  let domain = if domain != auto { domain } else {
    let xs = fit.data.x + if left-out != none { left-out.x } else { () }
    let (lo, hi) = (calc.min(..xs), calc.max(..xs))
    let margin = 0.05 * (hi - lo)
    (lo - margin, hi + margin)
  }
  // over several decades of positive x (doses, concentrations), samples evenly on a log scale
  let (lo, hi) = domain.map(v => if type(v) in (int, float) { v } else { utility.read-float(v, fit.x-unit) })
  let positive = if has-data { fit.data.x + if left-out != none { left-out.x } else { () } } else { (lo, hi) }
  let decades = calc.min(..positive) > 0 and calc.max(..positive) / calc.min(..positive) >= 100
  let xs = if decades {
    // lq.logspace takes the decimal exponents
    let (a, b) = (calc.log(calc.min(..positive)), calc.log(calc.max(..positive)))
    let (a, b) = if domain-given { (calc.log(calc.max(lo, 1e-300)), calc.log(calc.max(hi, 1e-300))) } else {
      (a - 0.05 * (b - a), b + 0.05 * (b - a))
    }
    lq.logspace(a, b, num: samples)
  } else { lq.linspace(lo, hi, num: samples) }
  // bands: behind the data, in the color of the curve; the wider prediction band first
  let bands = if band == none { () } else if type(band) == array { band } else { (band,) }
  let bands = bands.map(b => {
    let b = if type(b) == str { (kind: b) } else { b }
    assert(
      type(b) == dictionary and b.at("kind", default: none) in ("confidence", "prediction"),
      message: "zero-fit: `band` takes \"confidence\", \"prediction\", a dictionary with `kind` and options, or an array of these, got "
        + repr(b),
    )
    b
  })
  // with bands, the curve comes with its variances from the same plugin call
  assert(
    has-data or bands.all(b => b.kind != "prediction"),
    message: "zero-fit: a prediction band needs the data of the fit, a regression from known parameters has none.",
  )
  let propagated = if bands.len() > 0 { propagate(fit, xs, measurement: bands.any(b => b.kind == "prediction")) }
  let (xs, ys) = if propagated == none { map(regression, x: xs, float: true) } else { (xs, propagated.y) }
  let curve = if bands.len() > 0 { propagated.curve.map(v => if v == none { 0 } else { v }) }
  for b in bands.sorted(key: b => if b.kind == "prediction" { 0 } else { 1 }) {
    let options = b
    let kind = options.remove("kind")
    let factor = intervals.factor(options.remove("confidence", default: 95%), regression.dof)
    let variance = if kind == "prediction" {
      curve.zip(propagated.measurement).map(((a, b)) => a + b)
    } else { curve }
    let points = range(xs.len()).filter(i => utility.is-finite(ys.at(i)) and utility.is-finite(variance.at(i)))
    let half = points.map(i => factor * calc.sqrt(variance.at(i)))
    let transparency = if kind == "prediction" { 85% } else { 70% }
    let base = (shared + line).at("color", default: auto)
    let fill = if "fill" in options or type(base) != color { (:) } else { (fill: base.transparentize(transparency)) }
    let area = lq.fill-between(
      points.map(i => xs.at(i)),
      points.zip(half).map(((i, h)) => ys.at(i) - h),
      y2: points.zip(half).map(((i, h)) => ys.at(i) + h),
      z-index: 1,
      ..fill,
      ..options,
    )
    if "fill" not in options and fill == (:) {
      // the cycle color of the curve (see the excluded points), made transparent
      let render = area.plot
      area.plot = (plot, transform) => context {
        set circle(fill: circle.fill.transparentize(transparency))
        render(plot, transform)
      }
    }
    area.ignores-cycle = true
    plots.push(area)
  }

  plots.push(lq.plot(xs, ys, ..(mark: none, label: label) + shared + line))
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
