// zero-calc results as input: values computed in the lab journal with
// propagated uncertainties.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#import "/src/lib/zero-calc/src/zero-calc.typ" as zcalc
#set page(width: auto, height: auto, margin: 1pt)

#let d = fixtures.linear
#let pm(v, e) = str(v) + "+-" + str(e)

// y = (2 × measured) / 2 keeps value and uncertainty
#let ys = range(d.x.len()).map(i => zcalc.div(
  zcalc.mul(zi.m(pm(d.y.at(i), d.yerr.at(i))), zcalc.const(2)),
  zcalc.const(2),
))
#let r = regression.linear(d.x, ys)
#matches(r, d.ref.wls)

// zcalc.to-float and to-uncertainty are what zero-fit sees
#for (i, y) in ys.enumerate() {
  close(zcalc.to-float(y), d.y.at(i))
  close(zcalc.to-uncertainty(y), d.yerr.at(i))
}

// propagated uncertainties are used as weights: ln of concentrations
#let c = (
  zi.declare("mol L^-1")("1.00+-0.02"),
  zi.declare("mol L^-1")("0.61+-0.02"),
  zi.declare("mol L^-1")("0.37+-0.02"),
  zi.declare("mol L^-1")("0.22+-0.02"),
  zi.declare("mol L^-1")("0.14+-0.02"),
)
#let t = (0, 1, 2, 3, 4)
#let lnc = c.map(v => zcalc.ln(zcalc.div(v, zi.declare("mol L^-1")(1))))
#let k = regression.linear(t, lnc)
#assert.eq(k.method, "weighted least squares")
#let lnc-floats = c.map(v => calc.ln(zcalc.to-float(v)))
#let lnc-errors = c.map(v => zcalc.to-uncertainty(v) / zcalc.to-float(v))
#let k2 = regression.linear(t, lnc-floats, yerr: lnc-errors)
#close(k.fit.values.a, k2.fit.values.a, rtol: 1e-9)
#close(k.fit.errors.a, k2.fit.errors.a, rtol: 1e-9)
