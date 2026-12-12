// Michaelis–Menten kinetics as a custom model, against scipy.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#set page(width: auto, height: auto, margin: 1pt)

#let d = fixtures.michaelis_menten
#let model = $v(S) = (V S)/(K_M + S)$

#let r = regression.custom(model, d.x, d.y)
#matches(r, d.ref.ols)
#assert.eq(r.model, "custom")
#assert(r.fit.converged)
#matches(regression.custom(model, d.x, d.y, yerr: d.yerr), d.ref.wls)
#matches(regression.custom(model, d.x, d.y, xerr: d.xerr, yerr: d.yerr), d.ref.ev, error-rtol: 1e-4)

// parameters are available by name
#close(regression.custom(model, d.x, d.y).fit.values.K-M, d.ref.ols.values.at(1))
#assert.eq(type(r.V), content)
#assert.eq(type(r.K-M), content)

// the same model written differently gives the same fit
#for other in (
  $v(S) = V S / (K_M + S)$,
  $v(S) = V dot S/(S + K_M)$,
  $v(S) = V/(1 + K_M / S)$,
) {
  let o = regression.custom(other, d.x, d.y)
  close(o.fit.values.V, d.ref.ols.values.at(0), rtol: 1e-7, what: repr(other))
}
