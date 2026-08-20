#import "lib/zero-calc/src/zero-calc.typ"
#import "lib/zero-calc/src/lib/zero/src/zero.typ"
#import "utility.typ": *

#let num = zero.num.with(round: (mode: "places", precision: 4, pad: true))

#let ordinary-least-squares(x, y) = {
  let n = x.len()
  let meanx = mean(x)
  let meany = mean(y)
  let deltax = x.map(x => x - meanx)
  let sxx = sum-of-squares(deltax)
  let sxy = dot(deltax, y.map(y => y - meany))
  let a = sxy / sxx
  let b = meany - a * meanx
  (a: a, b: b, sxx: sxx, meanx: meanx, n: n)
}

#let weighted-least-squares(x, y, weights) = {
  let sum-weights = weights.sum()
  let w-dot-x = dot(weights, x)
  let w-dot-y = dot(weights, y)
  let swxx = dot(weights, elementwise-mul(x, x))
  let swxy = dot(weights, elementwise-mul(x, y))
  let delta = sum-weights * swxx - w-dot-x * w-dot-x
  assert(
    delta != 0,
    message: "regress: singular weighted design matrix (check for duplicate/degenerate x values or zero weights)",
  )
  let a = (sum-weights * swxy - w-dot-x * w-dot-y) / delta
  let b = (swxx * w-dot-y - w-dot-x * swxy) / delta
  let berr = calc.sqrt(swxx / delta)
  let aerr = calc.sqrt(sum-weights / delta)
  (a: a, b: b, aerr: aerr, berr: berr)
}

#let regression(
  x,
  y,
  xerr: none,
  yerr: none,
  x-unit: none,
  y-unit: none,
  iterations: 25,
  tolerance: 1e-10,
) = {
  assert-same-length((x, y, xerr, yerr))
  let n = x.len()
  assert(n >= 2, message: "regression.linear: need at least 2 data points for linear regression")

  let dof = n - 2
  assert(dof > 0, message: "regression.linear: need at least 3 data points to estimate parameter uncertainties")

  let a = none
  let b = none
  let aerr = none
  let berr = none
  let chi-squared = none
  let residuals = none
  let reduced-chi-squared = none

  let method = if xerr == none and yerr == none {
    let fit = ordinary-least-squares(x, y)
    a = fit.a
    b = fit.b
    residuals = elementwise-sub(y, x.map(x => b + a * x))
    let ss-res = sum-of-squares(residuals)
    let s2 = ss-res / dof
    aerr = calc.sqrt(s2 / fit.sxx)
    berr = calc.sqrt(s2 * (1.0 / n + calc.pow(fit.meanx, 2) / fit.sxx))

    "ordinary least squares"
  } else if xerr == none {
    let w = yerr.map(x => 1.0 / (x * x))
    let fit = weighted-least-squares(x, y, w)
    a = fit.a
    b = fit.b
    aerr = fit.aerr
    berr = fit.berr
    residuals = elementwise-sub(y, x.map(x => b + a * x))
    chi-squared = dot(w, residuals.map(x => x * x))
    reduced-chi-squared = chi-squared / dof

    "weighted least squares"
  } else {
    a = ordinary-least-squares(x, y).a
    let eps = 1e-300
    let fit = none
    let converged = false
    let iter = 0
    while iter < iterations and not converged {
      let w = range(n).map(i => {
        let ye = if yerr != none { yerr.at(i) } else { 0.0 }
        let xe = xerr.at(i)
        1.0 / (ye * ye + a * a * xe * xe + eps)
      })
      fit = weighted-least-squares(x, y, w)
      if calc.abs(fit.a - a) < tolerance { converged = true }
      a = fit.a
      iter += 1
    }
    b = fit.b
    aerr = fit.aerr
    berr = fit.berr
    residuals = elementwise-sub(y, x.map(x => b + a * x))
    let w-final = range(n).map(i => {
      let ye = if yerr != none { yerr.at(i) } else { 0.0 }
      let xe = xerr.at(i)
      1.0 / (ye * ye + a * a * xe * xe + eps)
    })
    chi-squared = dot(w-final, residuals.map(x => x * x))
    reduced-chi-squared = chi-squared / dof

    "effective variance"
  }
  let r-squared = r-squared(y, x.map(x => b + a * x))

  if type(x-unit) == function {
    x-unit = zero.impl.utility.retrieve-metadata(x-unit()).unit
  } else if type(x-unit) != dictionary and x-unit != none {
    x-unit = zero.impl.utility.retrieve-metadata(x-unit).unit
  }
  if type(y-unit) == function {
    y-unit = zero.impl.utility.retrieve-metadata(y-unit()).unit
  } else if type(y-unit) != dictionary and y-unit != none {
    y-unit = zero.impl.utility.retrieve-metadata(y-unit).unit
  }

  let a-unit = zero-calc.impl.units.multiply-unit((x-unit, zero-calc.impl.units.invert-unit(y-unit)))

  let b-unit = y-unit
  let a = (
    float: a,
    uncertainty: aerr,
    info: zero-calc.impl.utility.create-info(a, aerr, calc.floor(calc.log(calc.abs(a), base: 10))),
    round: (uncertainty-precision: 2),
    unit: a-unit,
  )
  let b = (
    float: b,
    uncertainty: berr,
    info: zero-calc.impl.utility.create-info(b, berr, calc.floor(calc.log(calc.abs(b), base: 10))),
    round: (uncertainty-precision: 2),
    unit: b-unit,
  )

  return (
    a: zero-calc.impl.utility.display(a),
    b: zero-calc.impl.utility.display(b),
    r-squared: num(r-squared),
    chi-squared: if chi-squared != none { num(chi-squared) },
    reduced-chi-squared: if reduced-chi-squared != none { num(reduced-chi-squared) },
    dof: dof,
    source: "linear regression",
    method: method,
  )
}



#let display(regression, x: $x$, y: $f$) = {
  zero.set-num(positive-sign: true)
  $#y\(#x) = #regression.a #context { zero.impl.num-state.get().product } #x #if regression.at("b", default: none) != none { regression.b } #if regression.at("r-squared", default: none) != none {
    zero.set-num(positive-sign: false)
    $; R^2 = #regression.r-squared$
  }$
}

#let display-inverse(regression) = {}

#let display-result(regression) = {
  zero.set-num(round: (mode: "places", follow-uncertainty: true, uncertainty-precision: (places: 4)))
  table(
    columns: 2,
    align: (left, right),
    table.header([*Parameter*], [*Value*]),
    [Slope], regression.a,
    [Intercept], regression.b,
    [$R^2$], regression.r-squared,
    [Reduced $chi^2$], regression.reduced-chi-squared,
    [Method], regression.method,
  )
}

#let map(regression, x: auto, y: auto) = {
  assert(
    not (x != auto and y != auto) and not (x == auto and y == auto),
    message: "solve.linear: Please specify x or y coordinates to solve for. 'solve(regression, x: foo)' or 'solve(regression, y: bar)'. ",
  )

  let a = zero.impl.utility.retrieve-metadata(regression.a)
  let b = zero.impl.utility.retrieve-metadata(regression.b)
  if x == auto {
    if type(y) != array {
      y = (y,)
    }
    a = 1 / a
    x = y.map(x => (x - b.float) * a)
  } else {
    if type(x) != array {
      x = (x,)
    }
    y = x.map(x => a.float * x + b.float)
  }

  return (x, y)
}
