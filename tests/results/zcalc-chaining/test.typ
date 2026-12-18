// Fitted parameters as input for zero-calc, e.g. ΔH = -R m from a van't
// Hoff plot, and uncertainty propagation through them.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#import "/src/lib/zero-calc/src/zero-calc.typ" as zcalc
#set page(width: auto, height: auto, margin: 1pt)

#let inv-t = (3.0e-3, 3.1e-3, 3.2e-3, 3.3e-3).map(v => zi.declare("K^-1")(v))
#let lnk = (2.10, 1.62, 1.18, 0.69)
#let r = regression.linear(inv-t, lnk)
// slope has the unit K
#assert(same-unit(unit-of(r.a), unit-of(zi.kelvin())))

#let R = zcalc.const(zi.declare("J mol^-1 K^-1")(8.314462618))
#let dh = zcalc.mul(R, r.a, zcalc.const(-1))
#close(zcalc.to-float(dh), -8.314462618 * r.fit.values.a, rtol: 1e-9)
#close(zcalc.to-uncertainty(dh), 8.314462618 * r.fit.errors.a, rtol: 1e-6)
#assert(same-unit(unit-of(dh), unit-of(zi.declare("J mol^-1")())))

// arithmetic between parameters
#let m = fixtures.michaelis_menten
#let mm = regression.custom($v(S) = (V S)/(K_M + S)$, m.x, m.y, units: (V: "mmol L^-1 min^-1", K-M: "mmol L^-1"))
#let efficiency = zcalc.div(mm.V, mm.K-M)
#close(zcalc.to-float(efficiency), mm.fit.values.V / mm.fit.values.K-M, rtol: 1e-9)
#assert(same-unit(unit-of(efficiency), unit-of(zi.declare("min^-1")())))
