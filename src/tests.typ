// Hypothesis and outlier tests, available as `zfit.test`.

/// Compare means with Student's $t$: one sample against `mu`, two samples (Welch's test, or Student's with `equal-variance: true`), or paired samples.
///
/// The same as R's `t.test`. Returns a dictionary with the test statistic `statistic` ($t$), the degrees of freedom `dof`, the p-value `p`, `significant` ($p < 1 - "level"$), the `estimate` (the mean, or the difference of the means) with its standard error as uncertainty, its confidence `interval` as `(lower, upper)` (`none` for the open side of a one-sided test), and `method`, `alternative` and `level`. Show it with `zfit.display.test` or `zfit.display.table`.
///
/// ```example
/// #let before = (0.412, 0.398, 0.425, 0.405, 0.418)
/// #let after = (0.436, 0.429, 0.452, 0.426, 0.441)
/// #let welch = zfit.test.t(before, after)
/// #zfit.display.test(welch) \
/// difference: #welch.estimate, significant: #welch.significant \
/// #zfit.display.test(zfit.test.t(before, after, paired: true)) \
/// #zfit.display.test(zfit.test.t(before, mu: 0.4, alternative: "greater"))
/// ```
///
/// -> dictionary
#let t(
  /// One sample, or two samples to compare (converted to the unit of the first): arrays of floats, zero numbers or quantities, zero-calc results or strings. -> array
  ..samples,
  /// The mean (one sample) or difference of the means (two samples) of the null hypothesis. -> int | float | str | content
  mu: 0,
  /// Whether `x` and `y` are paired, e.g. the same samples before and after: then their differences are tested. -> bool
  paired: false,
  /// Whether to assume equal variances (Student's test with pooled variance) instead of Welch's test. -> bool
  equal-variance: false,
  /// The alternative hypothesis: `"two-sided"` (the mean differs from `mu`), `"less"` or `"greater"` (the mean is less or greater than `mu`). -> str
  alternative: "two-sided",
  /// The confidence level, e.g. `95%` (a significance level of 5 %). -> ratio
  confidence: 95%,
  /// The unit of the values: given to plain numbers, and quantities are converted to it. -> none | str | function | content
  unit: none,
  /// `true` gives the estimate and its interval as plain floats. -> bool
  float: false,
) = {
  import "utility.typ"
  import "confidence.typ": level-of, check-alternative, hypothesis as run
  utility.assert-type(float, bool, "float", expected: "true or false")
  check-alternative(alternative)
  let level = level-of(confidence)
  if samples.named().len() > 0 {
    assert(false, message: "zero-fit: the t-test has no parameter `" + samples.named().keys().first() + "`")
  }
  let samples = samples.pos()
  assert(
    samples.len() in (1, 2),
    message: "zero-fit: the t-test compares one or two samples, got " + str(samples.len()),
  )
  let (x, y) = if samples.len() == 1 { (samples.first(), none) } else { samples }
  let dx = utility.read-values(x, unit, name: "the first sample")
  let unit = dx.unit
  let mu = utility.read-float(mu, unit)
  let y = if y != none { utility.read-values(y, unit, name: "the second sample").values }
  let r = run(
    test: "t",
    x: dx.values,
    y: y,
    mu: mu,
    paired: paired,
    equal-variance: equal-variance,
    alternative: alternative,
    level: level,
  )
  let (estimate, se, interval, alpha) = (r.estimate, r.se, r.interval, 1 - level)
  let e = utility.display-exponent(estimate, se)
  let value(v) = if v == none { none } else {
    utility.result-value(v, none, unit, float: float, round: utility.places-round(se / calc.pow(10.0, e)), e: e)
  }
  (
    test: "t",
    method: r.method,
    statistic: r.statistic,
    dof: if r.method == "welch" { r.dof } else { int(r.dof) },
    p: r.p,
    significant: r.p < alpha,
    alternative: alternative,
    level: level * 100%,
    estimate: utility.result-value(estimate, se, unit, float: float),
    interval: interval.map(value),
    means: r.means.map(value),
    mu: if float { mu } else { utility.parameter-quantity(mu, none, unit, constant: true) },
  )
}

/// Compare the variances of two samples with an F-test: $F = s_x^2 slash s_y^2$.
///
/// The same as R's `var.test`. Returns `statistic` ($F$), `dof` (both degrees of freedom), `p`, `significant`, the `estimate` (the ratio of the variances) and its confidence `interval`.
///
/// ```example
/// #let a = (10.2, 10.5, 9.8, 10.1, 10.4, 10.0)
/// #let b = (10.6, 9.1, 11.2, 9.7, 10.9, 9.4)
/// #zfit.display.test(zfit.test.f(a, b))
/// ```
///
/// -> dictionary
#let f(
  /// The first sample. -> array
  x,
  /// The second sample, converted to the unit of `x`. -> array
  y,
  /// The alternative hypothesis for the ratio $s_x^2 slash s_y^2$: `"two-sided"` (it differs from 1), `"less"` or `"greater"`. -> str
  alternative: "two-sided",
  /// The confidence level, e.g. `95%`. -> ratio
  confidence: 95%,
  /// The unit of the values. -> none | str | function | content
  unit: none,
  /// `true` gives the estimate and its interval as plain floats. -> bool
  float: false,
) = {
  import "utility.typ"
  import "confidence.typ": level-of, check-alternative, hypothesis as run
  utility.assert-type(float, bool, "float", expected: "true or false")
  check-alternative(alternative)
  let level = level-of(confidence)
  let dx = utility.read-values(x, unit, name: "x")
  let dy = utility.read-values(y, dx.unit, name: "y")
  let r = run(test: "f", x: dx.values, y: dy.values, alternative: alternative, level: level)
  let (statistic, p, alpha) = (r.statistic, r.p, 1 - level)
  let value(v) = if v == none { none } else { utility.result-value(v, none, none, float: float) }
  (
    test: "f",
    method: "f",
    statistic: statistic,
    dof: r.dof.map(int),
    p: p,
    significant: p < alpha,
    alternative: alternative,
    level: level * 100%,
    estimate: value(statistic),
    interval: r.interval.map(value),
  )
}

/// Compare the means of two or more groups with a one-way analysis of variance (ANOVA).
///
/// Returns `statistic` ($F$, the ratio of the mean squares between and within the groups), `dof` (between, within), `p`, `significant`, the sums of squares `ss-between` and `ss-within`, and the `means` of the groups.
///
/// ```example
/// #zfit.display.test(zfit.test.anova(
///   (4.2, 4.5, 4.1, 4.4),
///   (4.9, 5.1, 4.7, 5.0),
///   (4.3, 4.6, 4.4, 4.2),
/// ))
/// ```
///
/// -> dictionary
#let anova(
  /// The groups: arrays of values, converted to the unit of the first. -> array
  ..groups,
  /// The confidence level, e.g. `95%`. -> ratio
  confidence: 95%,
  /// The unit of the values. -> none | str | function | content
  unit: none,
  /// `true` gives the means as plain floats. -> bool
  float: false,
) = {
  import "utility.typ"
  import "confidence.typ": level-of, hypothesis as run
  utility.assert-type(float, bool, "float", expected: "true or false")
  let level = level-of(confidence)
  if groups.named().len() > 0 {
    assert(false, message: "zero-fit: anova has no parameter `" + groups.named().keys().first() + "`")
  }
  let groups = groups.pos()
  assert(groups.len() >= 2, message: "zero-fit: anova needs at least two groups, got " + str(groups.len()))
  let first = utility.read-values(groups.first(), unit, name: "the first group")
  let unit = first.unit
  let data = groups.map(g => utility.read-values(g, unit, name: "a group").values)
  let r = run(test: "anova", groups: data, level: level)
  let (d1, d2) = r.dof.map(int)
  let (statistic, p, ss-between, ss-within) = (r.statistic, r.p, r.ss-between, r.ss-within)
  (
    test: "anova",
    method: "anova",
    statistic: statistic,
    dof: (d1, d2),
    p: p,
    significant: p < 1 - level,
    level: level * 100%,
    ss-between: ss-between,
    ss-within: ss-within,
    means: r.means.zip(data).map(((m, g)) => utility.result-value(
      m,
      none,
      unit,
      float: float,
      round: utility.position-round(m, calc.sqrt(ss-within / d2 / g.len())),
    )),
  )
}

/// Test whether the most extreme value is an outlier with Grubbs's test, $G = max |x_i - overline(x)| slash s$, for normally distributed values.
///
/// Returns the `suspect` value and its `index`, `statistic` ($G$), the `critical` value $G_"crit"$, `p` (the Bonferroni bound) and `outlier` ($G > G_"crit"$). `alternative: "greater"` or `"less"` tests only the largest or smallest value. Remove an outlier and test again for a second one.
///
/// ```example
/// #let values = (10.1, 10.3, 9.9, 10.2, 10.0, 11.4)
/// #let g = zfit.test.grubbs(values)
/// #zfit.display.test(g) \
/// #g.suspect is an outlier: #g.outlier
/// ```
///
/// -> dictionary
#let grubbs(
  /// The values, at least 3. -> array
  values,
  /// `"two-sided"` tests the value farthest from the mean, `"greater"` the largest, `"less"` the smallest. -> str
  alternative: "two-sided",
  /// The confidence level, e.g. `95%`. -> ratio
  confidence: 95%,
  /// The unit of the values. -> none | str | function | content
  unit: none,
  /// `true` gives the suspect value as a plain float. -> bool
  float: false,
) = {
  import "utility.typ"
  import "confidence.typ": level-of, check-alternative, hypothesis as run
  utility.assert-type(float, bool, "float", expected: "true or false")
  check-alternative(alternative)
  let level = level-of(confidence)
  let d = utility.read-values(values, unit)
  let v = d.values
  let r = run(test: "grubbs", x: v, alternative: alternative, level: level)
  let (index, statistic, critical, p) = (r.index, r.statistic, r.critical, r.p)
  let error = calc.sqrt(utility.sample-variance(v) / v.len())
  (
    test: "grubbs",
    method: "grubbs",
    statistic: statistic,
    critical: critical,
    p: p,
    outlier: statistic > critical,
    alternative: alternative,
    level: level * 100%,
    suspect: utility.result-value(v.at(index), none, d.unit, float: float, round: utility.position-round(v.at(index), error)),
    index: index,
  )
}

/// Test whether the smallest or largest of 3 to 10 values is an outlier with Dixon's Q test, $Q = "gap" slash "range"$.
///
/// The critical values are those of Rorabacher (1991) for levels of 90 %, 95 % and 99 %. Returns the `suspect` value and its `index`, `statistic` ($Q$), the `critical` value $Q_"crit"$ and `outlier` ($Q > Q_"crit"$). For more values, use `zfit.test.grubbs`.
///
/// ```example
/// #let q = zfit.test.dixon((0.189, 0.167, 0.187, 0.183, 0.186, 0.182))
/// #zfit.display.test(q) \
/// #q.suspect is an outlier: #q.outlier
/// ```
///
/// -> dictionary
#let dixon(
  /// The values, 3 to 10. -> array
  values,
  /// The confidence level: `90%`, `95%` or `99%`. -> ratio
  confidence: 95%,
  /// The unit of the values. -> none | str | function | content
  unit: none,
  /// `true` gives the suspect value as a plain float. -> bool
  float: false,
) = {
  import "utility.typ"
  import "confidence.typ": level-of, hypothesis as run
  utility.assert-type(float, bool, "float", expected: "true or false")
  // the critical values (in the plugin) are tabulated for these levels
  let level = level-of(confidence)
  assert(
    (0.9, 0.95, 0.99).any(l => calc.abs(level - l) < 1e-9),
    message: "zero-fit: Dixon's Q test has critical values for 90%, 95% and 99%, got " + repr(confidence),
  )
  let d = utility.read-values(values, unit)
  let v = d.values
  let r = run(test: "dixon", x: v, level: level)
  let (index, statistic, critical) = (r.index, r.statistic, r.critical)
  let error = calc.sqrt(utility.sample-variance(v) / v.len())
  (
    test: "dixon",
    method: "dixon",
    statistic: statistic,
    critical: critical,
    p: none,
    outlier: statistic > critical,
    level: level * 100%,
    suspect: utility.result-value(v.at(index), none, d.unit, float: float, round: utility.position-round(v.at(index), error)),
    index: index,
  )
}
