// map without `float`: zero-calc quantities with the uncertainty of the fitted curve (from the covariance) and of the given values.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#import "/src/lib/zero-calc/src/zero-calc.typ" as zcalc
#set page(width: auto, height: auto, margin: 1pt)

#let r = regression.linear((0, 1, 2, 3, 4).map(zi.s), (0.1, 2.1, 3.9, 6.2, 7.9).map(zi.m), yerr: 0.2)
#let (a, b) = (r.fit.values.a, r.fit.values.b)
#let c = r.fit.covariance
#let curve-variance(x) = x * x * c.at(0).at(0) + 2 * x * c.at(0).at(1) + c.at(1).at(1)

// y at x: value and the uncertainty of the line
#let (xs, ys) = map(r, x: (0, 2.5, 10))
#for (i, x) in (0, 2.5, 10).enumerate() {
  close(zcalc.to-float(ys.at(i)), a * x + b)
  close(zcalc.to-uncertainty(ys.at(i)), calc.sqrt(curve-variance(x)), rtol: 1e-5)
  close(zcalc.to-float(xs.at(i)), x)
}
#assert(same-unit(unit-of(ys.first()), unit-of(zi.m(1))))
#assert(same-unit(unit-of(xs.first()), unit-of(zi.s(1))))

// the uncertainty of x adds a·σx
#let (_, ys) = map(r, x: zi.s("2.0+-0.5"))
#close(zcalc.to-uncertainty(ys.first()), calc.sqrt(curve-variance(2) + calc.pow(a * 0.5, 2)), rtol: 1e-5)

// x at y: the uncertainty of the line and of y, divided by the slope
#let (xs, ys) = map(r, y: ("5.0+-0.3", 5))
#let x0 = (5 - b) / a
#close(zcalc.to-float(xs.first()), x0)
#close(zcalc.to-uncertainty(xs.first()), calc.sqrt(curve-variance(x0) + 0.09) / a, rtol: 1e-5)
#close(zcalc.to-uncertainty(xs.last()), calc.sqrt(curve-variance(x0)) / a, rtol: 1e-5)
#close(zcalc.to-uncertainty(ys.first()), 0.3)

// samples along the curve
#let (xs, ys) = map(r, samples: 3)
#assert.eq(xs.len(), 3)
#close(zcalc.to-uncertainty(ys.last()), calc.sqrt(curve-variance(4)), rtol: 1e-5)

// a nonlinear model: the propagation matches the analytic derivative
#let e = regression.exponential((0, 1, 2, 3, 4), (5.1, 3.0, 1.9, 1.1, 0.68), yerr: 0.1)
#let (ea, eb) = (e.fit.values.a, e.fit.values.b)
#let ec = e.fit.covariance
#let x = 1.5
#let (ja, jb) = (calc.exp(eb * x), ea * x * calc.exp(eb * x))
#let (_, ys) = map(e, x: x)
#close(
  zcalc.to-uncertainty(ys.first()),
  calc.sqrt(ja * ja * ec.at(0).at(0) + 2 * ja * jb * ec.at(0).at(1) + jb * jb * ec.at(1).at(1)),
  rtol: 1e-4,
)

// `float: true` gives the plain numbers
#let (xs, ys) = map(r, x: 2.5, float: true)
#assert.eq(type(ys.first()), float)
#close(ys.first(), a * 2.5 + b)

// shown like any parameter
#map(r, x: 2.5).at(1).first(), #map(r, y: "5.0+-0.3").at(0).first()
