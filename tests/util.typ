// Shared helpers for the tests.
#import "/tests/fixtures.typ"

/// Assert |actual - expected| <= atol + rtol |expected|.
#let close(actual, expected, rtol: 1e-7, atol: 1e-12, what: "value") = {
  assert(
    type(actual) in (int, float) and actual == actual,
    message: what + ": expected a number close to " + repr(expected) + ", got " + repr(actual),
  )
  assert(
    calc.abs(actual - expected) <= atol + rtol * calc.abs(expected),
    message: what + ": expected " + repr(expected) + ", got " + repr(actual) + " (difference " + repr(actual - expected) + ")",
  )
}

/// Compare a regression with a reference fit from fixtures.typ.
/// Parameter uncertainties get a looser tolerance: scipy's covariance
/// comes from a finite-difference Jacobian.
#let matches(reg, ref, rtol: 1e-7, error-rtol: 1e-5, names: auto) = {
  let names = if names == auto { ref.names } else { names }
  assert.eq(reg.fit.names, names)
  for (j, name) in names.enumerate() {
    close(reg.fit.values.at(name), ref.values.at(j), rtol: rtol, what: "value of " + name)
    close(reg.fit.errors.at(name), ref.errors.at(j), rtol: error-rtol, what: "uncertainty of " + name)
  }
  close(reg.fit.r-squared, ref.r-squared, rtol: rtol, what: "R²")
  assert.eq(reg.method, ref.method)
  assert.eq(reg.dof, ref.dof)
  if "chi-squared" in ref {
    close(reg.fit.chi-squared, ref.chi-squared, rtol: error-rtol, what: "χ²")
    close(reg.fit.reduced-chi-squared, ref.reduced-chi-squared, rtol: error-rtol, what: "reduced χ²")
  } else {
    assert.eq(reg.fit.chi-squared, none)
    assert.eq(reg.reduced-chi-squared, none)
  }
}

/// Unit of a quantity (content) as zero's unit dictionary.
#let unit-of(q) = {
  import "/src/lib/zero-calc/src/zero-calc.typ": impl
  impl.utility.normalise-quantity(q).at("unit", default: none)
}

#let same-unit(a, b) = {
  import "/src/lib/zero-calc/src/zero-calc.typ": impl
  impl.units.equal(a, b)
}
