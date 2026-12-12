#import "lib/zero/src/zero.typ": num as zero-num
// #import "@preview/zero-calc:0.7.1"
#import "lib/zero-calc/src/zero-calc.typ": (
  impl.operations.to-unit,
  impl.units.resolve-unit,
  impl.utility-display.display-info,
  impl.utility.is-finite,
  impl.utility.make-quantity,
  impl.utility.read-value,
)

#let zc-utility = zero-calc.impl.utility
#let zc-operations = zero-calc.impl.operations
#let zc-units = zero-calc.impl.units
#let zc-display = zero-calc.impl.utility-display

#let is-finite(x) = type(x) in (int, float) and x == x and calc.abs(x) != float.inf

#let linspace(start, stop, num) = {
  if num == 1 { return (float(start),) }
  range(num).map(i => start + (stop - start) * i / (num - 1))
}

/// Turn a unit specification into zero's unit dictionary (or none).
/// Accepts `zi.m`, `zi.m()`, `zi.declare("mol L^-1")`, a quantity, or a string.
#let resolve-unit(unit) = {
  if unit == none or unit == auto { return none }
  if type(unit) == function { unit = unit() }
  if type(unit) == str { unit = zero.zi.declare(unit)() }
  if type(unit) == dictionary and "numerator" in unit { return unit }
  let data = zc-utility.normalise-quantity(unit)
  assert(data != none, message: "zero-fit: cannot read a unit from " + repr(unit))
  data.at("unit", default: none)
}

/// A string that starts like a number ("1.2", "-3,5", "2.5+-0.1", ...).
#let looks-numeric(s) = s.trim().match(regex("^[-+−]?(\\d+([.,]\\d*)?|[.,]\\d+)")) != none

#let read-value(value) = {
  if type(value) in (int, float) {
    return (float: float(value), uncertainty: none, unit: none, raw: none)
  }
  if type(value) == str {
    assert(
      looks-numeric(value),
      message: "zero-fit: cannot interpret " + repr(value) + " as a number.",
    )
    value = value.trim()
  }
  let readable = type(value) in (str, content) or (type(value) == dictionary and ("info" in value or "float" in value))
  let data = if readable { zc-utility.normalise-quantity(value) }
  assert(
    data != none,
    message: "zero-fit: cannot interpret "
      + repr(value)
      + " as a number. Use floats, zero numbers/quantities, zero-calc results or strings like \"1.2+-0.1\".",
  )
  (
    float: float(zc-utility.as-float(data)),
    uncertainty: zc-utility.as-uncertainty(data),
    unit: data.at("unit", default: none),
    raw: data,
  )
}

/// Convert a read value to `target` if it carries a different unit.
#let to-unit(value, target) = {
  if value.unit == none or target == none or zc-units.equal(value.unit, target) { return value }
  let converted = zc-operations.convert-units(value.raw, target)
  (
    float: float(zc-utility.as-float(converted)),
    uncertainty: zc-utility.as-uncertainty(converted),
    unit: target,
    raw: converted,
  )
}

/// Normalise one axis. Returns (values, errors, unit) with plain floats.
/// `err-name` is the argument holding the uncertainties, for messages.
#let read-axis(values, errors, unit, name, err-name: auto) = {
  let err-name = if err-name == auto { name + "err" } else { err-name }
  assert(
    type(values) == array,
    message: "zero-fit: `" + name + "` must be an array of values, got " + str(type(values)),
  )
  let data = values.map(read-value)
  let target = resolve-unit(unit)
  if target == none {
    let with-unit = data.find(d => d.unit != none)
    if with-unit != none { target = with-unit.unit }
  }
  data = data.map(d => to-unit(d, target))

  let errs = if errors == none {
    let found = data.map(d => d.uncertainty)
    if found.all(e => e == none) { none } else {
      assert(
        found.all(e => e != none),
        message: "zero-fit: some `"
          + name
          + "` values have an uncertainty and others don't. Give every value one, or pass `"
          + err-name
          + "` explicitly (`"
          + err-name
          + ": 0` ignores them).",
      )
      found
    }
  } else {
    let list = if type(errors) == array { errors } else { (errors,) * values.len() }
    assert(
      list.len() == values.len(),
      message: "zero-fit: `"
        + err-name
        + "` has "
        + str(list.len())
        + " entries but `"
        + name
        + "` has "
        + str(values.len()),
    )
    list.map(e => to-unit(read-value(e), target).float)
  }
  if errs != none {
    errs = errs.map(e => calc.abs(float(e)))
    if errs.all(e => e == 0) {
      errs = none
    } else {
      assert(
        errs.all(e => e > 0),
        message: "zero-fit: some `" + name + "` uncertainties are zero. Either all or none of them can be zero.",
      )
    }
  }
  (values: data.map(d => d.float), errors: errs, unit: target)
}

#let read-data(x, y, xerr, yerr, x-unit, y-unit) = {
  let xs = read-axis(x, xerr, x-unit, "x")
  let ys = read-axis(y, yerr, y-unit, "y")
  assert(
    xs.values.len() == ys.values.len(),
    message: "zero-fit: `x` and `y` must have the same length, got "
      + str(xs.values.len())
      + " and "
      + str(ys.values.len()),
  )
  (
    x: xs.values,
    y: ys.values,
    xerr: xs.errors,
    yerr: ys.errors,
    x-unit: xs.unit,
    y-unit: ys.unit,
  )
}

/// Uncertainty to show: none if missing or at round-off level (exact data).
#let shown-uncertainty(value, uncertainty) = {
  if uncertainty == none or not is-finite(uncertainty) or uncertainty <= 1e-12 * calc.abs(value) { none } else {
    uncertainty
  }
}

/// Power of ten used to display a value: none between 1e-3 and 1e4.
#let display-exponent(value, uncertainty) = {
  let magnitude = calc.max(calc.abs(value), if uncertainty != none { uncertainty } else { 0 })
  if magnitude == 0 { magnitude = 1 }
  let e = calc.floor(calc.log(magnitude, base: 10))
  if e > -3 and e < 4 { 0 } else { e }
}

/// A zero-calc quantity for a fitted parameter. Displays like a zero
/// quantity and can be passed straight into `zcalc` operations.
///
/// - args: options for zero (`round`, `exponent`, `unit-separator`, ...).
///   A `round` dictionary is merged into the default rounding.
/// - show-error: false shows the value without its uncertainty, rounded
///   like the full number
/// - show-units: false leaves out the unit
#let parameter-quantity(value, uncertainty, unit, show-error: true, show-units: true, ..args) = {
  let uncertainty = shown-uncertainty(value, uncertainty)
  let e = display-exponent(value, uncertainty)
  let round = (mode: "figures", precision: 4, uncertainty-precision: 2, pad: true)
  let named = args.named()
  let user-round = named.remove("round", default: (:))
  assert(
    type(user-round) == dictionary,
    message: "zero-fit: `round` must be a dictionary of zero rounding options, e.g. (precision: 3), got "
      + repr(user-round),
  )
  if args.pos().len() > 0 { panic("zero-fit: unexpected positional argument " + repr(args.pos().first())) }
  zc-display.display-info(
    (
      float: value,
      uncertainty: uncertainty,
      info: zc-utility.create-info(value, uncertainty, e),
      round: round + user-round,
      unit: if show-units { unit },
      args: arguments(..named),
    ),
    part: if show-error { "both" } else { "value" },
  )
}

#let statistic(value, ..args) = if value == none { none } else {
  let named = args.named()
  let round = named.remove("round", default: (:))
  assert(
    type(round) == dictionary,
    message: "zero-fit: `round` must be a dictionary of zero rounding options, e.g. (precision: 3), got " + repr(round),
  )
  zero.num(value, round: (mode: "places", precision: 4, pad: true) + round, ..named)
}

/// Assemble the result dictionary every regression returns.
///
/// - model: the model description (see models.typ)
/// - solution: the plugin's fit (params, covariance, chi-squared, method, fitted)
#let make-result(model, data, solution, float: false, excluded: none) = {
  let n = data.x.len()
  let p = solution.params
  let names = model.names
  let errors = if solution.covariance == none { (none,) * p.len() } else {
    range(p.len()).map(j => {
      let c = solution.covariance.at(j).at(j)
      if c != none and is-finite(c) and c >= 0 { calc.sqrt(c) }
    })
  }
  let residuals = range(n).map(i => {
    let f = solution.fitted.at(i)
    if f == none { float.nan } else { data.y.at(i) - f }
  })
  let y-mean = data.y.sum() / n
  let ss-res = residuals.map(r => r * r).sum()
  let ss-tot = data.y.map(v => (v - y-mean) * (v - y-mean)).sum()
  let scale = calc.max(data.y.map(v => v * v).sum(), 1e-300)
  let r-squared = if ss-tot <= 1e-24 * scale { if ss-res <= 1e-20 * scale { 1.0 } else { 0.0 } } else {
    1 - ss-res / ss-tot
  }
  let dof = n - p.len()
  let chi-squared = if solution.weighted { solution.chi-squared }
  let reduced = if solution.weighted { chi-squared / dof }
  let units = (model.units)(data.x-unit, data.y-unit, p)

  let parameters = (:)
  for (j, name) in names.enumerate() {
    parameters.insert(name, if float { p.at(j) } else { parameter-quantity(p.at(j), errors.at(j), units.at(j)) })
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
      r-squared: statistic(r-squared),
      chi-squared: statistic(chi-squared),
      reduced-chi-squared: statistic(reduced),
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
      params: p,
      x-unit: data.x-unit,
      y-unit: data.y-unit,
      x-range: (calc.min(..data.x), calc.max(..data.x)),
      data: (x: data.x, y: data.y, xerr: data.xerr, yerr: data.yerr),
      excluded: excluded,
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

/// Entries of `dict` by parameter name.
#let by-name(dict, names, what) = {
  let found = (:)
  for (key, value) in dict {
    let key = key.replace("_", "-")
    assert(
      key in names,
      message: "zero-fit: `"
        + what
        + "` has an entry for `"
        + key
        + "`, but the parameters of the model are "
        + names.map(n => "`" + n + "`").join(", "),
    )
    found.insert(key, value)
  }
  found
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

/// Read values into floats in one unit. Uncertainties of the values are
/// kept in `errors` (none where a value has none).
#let read-values(values, unit, name: "values") = {
  assert(
    type(values) == array,
    message: "zero-fit: `" + name + "` must be an array of values, got " + str(type(values)),
  )
  assert(values.len() > 0, message: "zero-fit: `" + name + "` is empty.")
  let data = values.map(read-value)
  let target = resolve-unit(unit)
  if target == none {
    let with-unit = data.find(d => d.unit != none)
    if with-unit != none { target = with-unit.unit }
  }
  data = data.map(d => to-unit(d, target))
  (values: data.map(d => d.float), errors: data.map(d => d.uncertainty), unit: target)
}

#let assert-at-least(values, n, what) = assert(
  values.len() >= n,
  message: "zero-fit: " + what + " needs at least " + str(n) + " values, got " + str(values.len()),
)

#let square-unit(unit) = zc-units.pow-unit(unit, 2)

#let float-average(xs) = xs.sum() / xs.len()

#let sample-variance(xs) = {
  let m = float-average(xs)
  xs.map(x => (x - m) * (x - m)).sum() / (xs.len() - 1)
}

#let interpolate-percentile(sorted, p) = {
  let position = p * (sorted.len() - 1)
  let lower = calc.floor(position)
  let upper = calc.ceil(position)
  sorted.at(lower) + (sorted.at(upper) - sorted.at(lower)) * (position - lower)
}

#let fraction(p) = {
  let p = if type(p) == ratio { p / 100% } else { p }
  assert(
    type(p) in (int, float) and p >= 0 and p <= 1,
    message: "zero-fit: the percentile must be between 0% and 100% (or 0 and 1), got " + repr(p),
  )
  float(p)
}

#let none-to-nan(values) = values.map(v => if v == none { float.nan } else { v })

/// Split read data into the points to fit and the excluded ones (see `exclude` of the regressions).
#let split-excluded(data, exclude) = {
  let n = data.x.len()
  let mask = if exclude == none { (false,) * n } else {
    let x-value(v) = to-unit(read-value(v), data.x-unit).float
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
