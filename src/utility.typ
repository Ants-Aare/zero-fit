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

/// zero's type check with zero-fit's name in the message.
#let assert-type(
  /// Value to check -> any
  value,
  /// Allowed type or types -> type | array
  types,
  /// Name of the parameter -> str
  name,
  /// What the value must be, e.g. `"a dictionary of options"`. By default,
  /// the allowed types. -> auto | str
  expected: auto,
) = {
  let types = if type(types) == array { types } else { (types,) }
  if type(value) not in types {
    let expected = if expected == auto { "of type " + types.map(str).join(" or ") } else { expected }
    assert(false, message: "zero-fit: `" + name + "` must be " + expected + ", got " + repr(value))
  }
}

/// Checks that `value` is the result of a regression; `what` names the function for the message.
#let assert-regression(value, what) = {
  if type(value) != dictionary or "fit" not in value {
    assert(false, message: "zero-fit: " + what + " needs the result of a regression, got " + repr(value))
  }
}

/// A value as a float in `unit` (see zero-calc's `utility.read-value`).
#let read-float(value, unit) = (
  to-unit(read-value(value), unit).float
)

/// Read values into floats in one unit. Uncertainties of the values are
/// kept in `errors` (none where a value has none).
#let read-values(values, unit, name: "values", allow-empty: false) = {
  assert(
    type(values) == array,
    message: "zero-fit: `" + name + "` must be an array of values, got " + str(type(values)),
  )
  if not allow-empty and values.len() == 0 { assert(false, message: "zero-fit: `" + name + "` is empty.") }
  // plain numbers: nothing to read or convert (`map(type)` with a built-in function, no closure per value)
  if values.map(type).dedup().all(t => t == int or t == float) {
    return (values: values.map(float), errors: (none,) * values.len(), unit: resolve-unit(unit))
  }
  let data = values.map(v => read-value(v))
  let target = resolve-unit(unit)
  if target == none {
    let with-unit = data.find(d => d.unit != none)
    if with-unit != none { target = with-unit.unit }
  }
  data = data.map(d => to-unit(d, target))
  (values: data.map(d => d.float), errors: data.map(d => d.uncertainty), unit: target)
}

/// Normalise one axis. Returns (values, errors, unit) with plain floats.
/// `err-name` is the argument holding the uncertainties, for messages.
#let read-axis(values, errors, unit, name, err-name: auto) = {
  let err-name = if err-name == auto { name + "err" } else { err-name }
  let data = read-values(values, unit, name: name, allow-empty: true)
  let target = data.unit

  let errs = if errors == none {
    let found = data.errors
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
    list.map(e => read-float(e, target))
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
  (values: data.values, errors: errs, unit: target)
}

/// `label` with the primes of the `order`-th derivative: y′, y″, y‴, y⁗, then y⁽⁵⁾.
#let prime(label, order) = {
  if order == 0 { return label }
  let primes = (sym.prime, sym.prime.double, sym.prime.triple, sym.prime.quad)
  math.attach(label, tr: if order <= primes.len() { primes.at(order - 1) } else { $(#order)$ })
}

/// Checks that the arrays `x` and `y` have the same length.
#let assert-same-length(x, y) = {
  if x.len() != y.len() {
    assert(false, message: "zero-fit: `x` and `y` must have the same length, got " + str(x.len()) + " and " + str(y.len()))
  }
}

/// Uncertainty to show: none if missing or at round-off level (exact data).
#let shown-uncertainty(value, uncertainty) = {
  if (
    uncertainty == none or not is-finite(uncertainty) or not is-finite(value) or uncertainty <= 1e-12 * calc.abs(value)
  ) { none } else {
    uncertainty
  }
}

/// Power of ten used to display a value: none between 1e-3 and 1e4.
#let display-exponent(value, uncertainty) = {
  if not is-finite(value) { return 0 }
  let magnitude = calc.max(calc.abs(value), if uncertainty != none { uncertainty } else { 0 })
  if magnitude == 0 { magnitude = 1 }
  let e = calc.floor(calc.log(magnitude, base: 10))
  if e > -3 and e < 4 { 0 } else { e }
}

/// The `round` option (a dictionary of zero rounding options) and the other named arguments.
#let round-option(args) = {
  let named = args.named()
  let round = named.remove("round", default: (:))
  assert-type(round, dictionary, "round", expected: "a dictionary of zero rounding options, e.g. (precision: 3)")
  (round, named)
}

/// A zero-calc quantity for a fitted parameter. Displays like a zero
/// quantity and can be passed straight into `zcalc` operations.
///
/// - args: options for zero (`round`, `exponent`, `unit-separator`, ...).
///   A `round` dictionary is merged into the default rounding.
/// - show-error: false shows the value without its uncertainty, rounded
///   like the full number
/// - show-units: false leaves out the unit
#let parameter-quantity(
  value,
  uncertainty,
  unit,
  show-error: true,
  show-units: true,
  constant: false,
  e: auto,
  ..args,
) = {
  let uncertainty = if constant { none } else { shown-uncertainty(value, uncertainty) }
  let e = if e == auto { display-exponent(value, uncertainty) } else { e }
  // a constant (a fixed parameter) is exact: shown as it is and never limits the precision in zcalc
  let round = if constant { (precision: none) } else { (mode: "figures", precision: 4, uncertainty-precision: 2, pad: true) }
  let (user-round, named) = round-option(args)
  if args.pos().len() > 0 { panic("zero-fit: unexpected positional argument " + repr(args.pos().first())) }
  let quantity = make-quantity(
    value,
    uncertainty: uncertainty,
    e: e,
    round: round + user-round,
    unit: if show-units { unit },
    args: arguments(..named),
  )
  display-info(if constant { quantity + (constant: true) } else { quantity }, part: if show-error { "both" } else { "value" })
}

/// A result as a zero-calc quantity, or as the plain float with `float: true`. `round`: zero's
/// rounding options, merged into the default of 4 significant figures.
#let result-value(value, uncertainty, unit, float: false, round: (:), e: auto) = if float { value } else {
  parameter-quantity(value, uncertainty, unit, round: round, e: e)
}

/// Rounding to the last shown digit of an uncertainty `error` (2 significant figures), as decimal places.
#let places-round(error) = {
  if error == none or not is-finite(error) or error <= 0 { return (:) }
  let place(x) = calc.floor(calc.log(x, base: 10))
  let step = calc.pow(10.0, place(error) - 1)
  (mode: "places", precision: calc.max(1 - place(calc.round(error / step) * step), 0))
}

/// Rounding of a spread (standard deviation, variance, ...): 2 significant figures, like an uncertainty.
#let spread-round = (mode: "figures", precision: 2)

/// Rounding of a position (median, percentile, ...): to the last digit of the mean, whose standard
/// error `error` is shown with 2 significant figures. Without a standard error, the default.
#let position-round(value, error) = {
  if error == none or not is-finite(error) or error <= 0 or not is-finite(value) { return (:) }
  let place(x) = calc.floor(calc.log(x, base: 10))
  let step = calc.pow(10.0, place(error) - 1)
  let last = place(calc.round(error / step) * step) - 1
  if value == 0 { return (mode: "places", precision: calc.max(-last, 0)) }
  (mode: "figures", precision: calc.max(place(calc.abs(value)) - last + 1, 1))
}

#let statistic(value, ..args) = if value == none { none } else {
  let (round, named) = round-option(args)
  zero-num(value, round: (mode: "places", precision: 4, pad: true) + round, ..named)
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

#let assert-at-least(values, n, what) = assert(
  values.len() >= n,
  message: "zero-fit: " + what + " needs at least " + str(n) + " values, got " + str(values.len()),
)

#let float-average(xs) = xs.sum() / xs.len()

/// $sum (a - overline(a)) (b - overline(b))$ of two arrays of floats with the same length.
#let centered-sum(a, b) = {
  let (ma, mb) = (float-average(a), float-average(b))
  range(a.len()).map(i => (a.at(i) - ma) * (b.at(i) - mb)).sum()
}

#let sample-variance(xs) = centered-sum(xs, xs) / (xs.len() - 1)

/// The mean of floats and its standard error (none for a single value).
#let mean-with-error(xs) = (float-average(xs), if xs.len() >= 2 { calc.sqrt(sample-variance(xs) / xs.len()) })

/// The most frequent floats, in the order they first appear; none when no value repeats.
#let modes(xs) = {
  let counts = (:)
  for v in xs {
    let key = repr(v)
    counts.insert(key, counts.at(key, default: 0) + 1)
  }
  let most = calc.max(0, ..counts.values())
  if most < 2 { return none }
  // each mode once: remove its count when it is taken
  let found = ()
  for v in xs {
    let key = repr(v)
    if counts.at(key, default: 0) == most {
      found.push(v)
      let _ = counts.remove(key)
    }
  }
  found
}

#let interpolate-percentile(sorted, p) = {
  let position = p * (sorted.len() - 1)
  let lower = calc.floor(position)
  let upper = calc.ceil(position)
  sorted.at(lower) + (sorted.at(upper) - sorted.at(lower)) * (position - lower)
}

#let percentile-fraction(p) = {
  let p = if type(p) == ratio { p / 100% } else { p }
  assert(
    type(p) in (int, float) and p >= 0 and p <= 1,
    message: "zero-fit: the percentile must be between 0% and 100% (or 0 and 1), got " + repr(p),
  )
  float(p)
}
