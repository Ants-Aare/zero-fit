// `guess` and `units` of custom models.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#set page(width: auto, height: auto, margin: 1pt)

#let d = fixtures.michaelis_menten
#let model = $v(S) = (V S)/(K_M + S)$

// guesses by name; `_` and `-` are both accepted; quantities work
#for guess in ((V: 100, K-M: 1), (V: 100, K_M: 1), (K-M: zi.declare("mol L^-1")(1)), (:)) {
  let r = regression.custom(model, d.x, d.y, guess: guess)
  close(r.fit.values.V, d.ref.ols.values.at(0), rtol: 1e-7)
}

// units for parameters, any unit spelling
#let r = regression.custom(
  model,
  d.x,
  d.y,
  units: (V: zi.declare("mmol L^-1 min^-1"), K_M: "mmol L^-1"),
)
#assert(same-unit(unit-of(r.V), unit-of(zi.declare("mmol L^-1 min^-1")())))
#assert(same-unit(unit-of(r.K-M), unit-of(zi.declare("mmol L^-1")())))

// parameters without a unit entry stay unitless
#let r2 = regression.custom(model, d.x, d.y, units: (V: zi.declare("mmol L^-1 min^-1")))
#assert.eq(unit-of(r2.K-M), none)
