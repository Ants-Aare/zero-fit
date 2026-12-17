// Confidence intervals: the `confidence` option of the display functions, statistics and map.
//
//   95%                                  Student's t with the degrees of freedom of the fit or mean
//   (level: 95%, distribution: "t")      the same
//   (level: 95%, distribution: "normal") the normal distribution
//   (k: 2)                               a coverage factor
//   (sigma: 3)                           multiples of the standard uncertainty
//   none                                 the standard uncertainty

#import "models.typ": fitter

#let distribution(name, ..args) = {
  let value = cbor(fitter.distribution(cbor.encode((fn: name, args: args.pos().map(float))))).value
  if value == none { float.nan } else { value }
}

/// The numbers of a test from `zfit.test`, computed by the plugin; problems with the data are reported here.
#let hypothesis(..args) = {
  let result = cbor(fitter.hypothesis(cbor.encode(args.named())))
  if "error" in result { assert(false, message: "zero-fit: " + result.error) }
  result
}

/// P(T ≤ t) for Student's t with `dof` degrees of freedom.
#let t-cdf(t, dof) = distribution("t-cdf", t, dof)

/// The p-quantile of the standard normal distribution (Acklam, relative error < 1.2e-9).
#let normal-quantile(p) = distribution("normal-quantile", p)

/// The p-quantile of Student's t with `dof` degrees of freedom.
#let t-quantile(p, dof) = if dof > 1e7 { normal-quantile(p) } else { distribution("t-quantile", p, dof) }

/// P(F ≤ f) for the F distribution with `d1` and `d2` degrees of freedom.
#let f-cdf(f, d1, d2) = distribution("f-cdf", f, d1, d2)

/// The p-quantile of the F distribution.
#let f-quantile(p, d1, d2) = distribution("f-quantile", p, d1, d2)

/// The level of a statistical test: `95%` or `(level: 95%)`.
#let level-of(confidence) = {
  let level = if type(confidence) == dictionary and confidence.keys() == ("level",) { confidence.level } else {
    confidence
  }
  assert(
    type(level) == ratio and level > 0% and level < 100%,
    message: "zero-fit: the `confidence` of a test must be a level like 95%, got " + repr(confidence),
  )
  float(level / 100%)
}

#let check-alternative(alternative) = assert(
  alternative in ("two-sided", "less", "greater"),
  message: "zero-fit: `alternative` must be \"two-sided\", \"less\" or \"greater\", got " + repr(alternative),
)

/// The `confidence` option as a dictionary: (distribution: "t" | "normal", level: ratio) or (k: k) or
/// (sigma: n), or none.
#let parse(spec) = {
  let message = (
    "zero-fit: `confidence` takes a level like 95%, (level: 95%, distribution: \"normal\"), (k: 2), (sigma: 3) or none, got "
      + repr(spec)
  )
  if spec == none { return none }
  let check-level(level) = assert(type(level) == ratio and level > 0% and level < 100%, message: message)
  if type(spec) == ratio {
    check-level(spec)
    return (distribution: "t", level: spec)
  }
  assert(type(spec) == dictionary, message: message)
  if "k" in spec or "sigma" in spec {
    assert(spec.len() == 1, message: message)
    let (key, value) = spec.pairs().first()
    assert(type(value) in (int, float) and value > 0, message: message)
    return spec
  }
  assert(spec.keys().all(k => k in ("level", "distribution")) and "level" in spec, message: message)
  check-level(spec.level)
  let distribution = spec.at("distribution", default: "t")
  assert(distribution in ("t", "normal"), message: message)
  (distribution: distribution, level: spec.level)
}

/// The factor the standard uncertainty is multiplied with. `dof`: degrees of freedom for Student's t.
#let factor(spec, dof) = {
  let spec = parse(spec)
  if spec == none { return 1 }
  if "k" in spec { return float(spec.k) }
  if "sigma" in spec { return float(spec.sigma) }
  let p = 0.5 + float(spec.level / 100%) / 2
  if spec.distribution == "normal" { return normal-quantile(p) }
  assert(
    dof != none,
    message: "zero-fit: a confidence interval with Student's t needs the degrees of freedom: give `dof` to zfit.regression.known, or use (k: 2) or (level: 95%, distribution: \"normal\").",
  )
  assert(
    type(dof) in (int, float) and dof > 0,
    message: "zero-fit: a confidence interval with Student's t needs at least one degree of freedom, got "
      + repr(dof)
      + ". Use more data, (k: 2) or (level: 95%, distribution: \"normal\").",
  )
  t-quantile(p, dof)
}

/// What the interval is, for a table: e.g. "95 % confidence interval (t, ν = 3)". Needs `context`.
#let describe(spec, dof) = {
  import "locale.typ"
  let spec = parse(spec)
  if spec == none { return none }
  if "k" in spec { return [$k = #spec.k$] }
  if "sigma" in spec { return [$#spec.sigma sigma$] }
  let level = calc.round(float(spec.level / 100%) * 100, digits: 4)
  let detail = if spec.distribution == "normal" { [normal] } else { [$t$, $nu = #dof$] }
  [#level~% #locale.term("confidence-interval") (#detail)]
}
