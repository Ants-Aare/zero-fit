// The wasm solver and the Typst solver must agree on the built-in models.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#set page(width: auto, height: auto, margin: 1pt)

#let compare(builtin, custom, rtol: 1e-7) = {
  assert.eq(builtin.method, custom.method)
  for name in builtin.fit.names {
    close(custom.fit.values.at(name), builtin.fit.values.at(name), rtol: rtol, what: name)
    close(custom.fit.errors.at(name), builtin.fit.errors.at(name), rtol: rtol * 100, what: "σ " + name)
  }
  close(custom.fit.r-squared, builtin.fit.r-squared, rtol: rtol)
  if builtin.fit.chi-squared != none { close(custom.fit.chi-squared, builtin.fit.chi-squared, rtol: rtol * 100) }
}

#for (d, builtin, model) in (
  (fixtures.linear, regression.linear, $y = a x + b$),
  (fixtures.quadratic, regression.quadratic, $y = a x^2 + b x + c$),
  (fixtures.cubic, regression.polynomial.with(degree: 3), $y = a x^3 + b x^2 + c x + d$),
  (fixtures.exponential, regression.exponential, $y = a e^(b x)$),
  (fixtures.logarithmic, regression.logarithmic, $y = a ln(x) + b$),
  (fixtures.power, regression.power, $y = a x^b$),
) {
  compare(builtin(d.x, d.y), regression.custom(model, d.x, d.y))
  compare(builtin(d.x, d.y, yerr: d.yerr), regression.custom(model, d.x, d.y, yerr: d.yerr))
  compare(
    builtin(d.x, d.y, xerr: d.xerr, yerr: d.yerr),
    regression.custom(model, d.x, d.y, xerr: d.xerr, yerr: d.yerr),
    rtol: 1e-6,
  )
}
