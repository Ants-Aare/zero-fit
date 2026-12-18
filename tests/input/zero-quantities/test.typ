// Arrays of zero quantities: values, units and uncertainties are read
// from them automatically.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#set page(width: auto, height: auto, margin: 1pt)

#let d = fixtures.linear
#let pm(v, e) = str(v) + "+-" + str(e)

// y with uncertainties -> weighted least squares
#let xs = d.x.map(v => zi.s(v))
#let ys = range(d.x.len()).map(i => zi.m(pm(d.y.at(i), d.yerr.at(i))))
#let r = regression.linear(xs, ys)
#matches(r, d.ref.wls)
#assert(same-unit(r.fit.x-unit, unit-of(zi.s())))
#assert(same-unit(r.fit.y-unit, unit-of(zi.m())))
// slope in m/s, intercept in m
#assert(same-unit(unit-of(r.a), unit-of(zi.declare("m s^-1")())))
#assert(same-unit(unit-of(r.b), unit-of(zi.m())))

// x and y with uncertainties -> effective variance
#let xs-err = range(d.x.len()).map(i => zi.s(pm(d.x.at(i), d.xerr.at(i))))
#matches(regression.linear(xs-err, ys), d.ref.ev)

// quantities without uncertainty -> ordinary least squares
#matches(regression.linear(d.x.map(v => zi.s(v)), d.y.map(v => zi.m(v))), d.ref.ols)

// every model reads quantities
#let e = fixtures.exponential
#let ey = range(e.x.len()).map(i => zi.declare("mol L^-1")(pm(e.y.at(i), e.yerr.at(i))))
#let ex = range(e.x.len()).map(i => zi.s(pm(e.x.at(i), e.xerr.at(i))))
#matches(regression.exponential(ex, ey), e.ref.ev)
#let m = fixtures.michaelis_menten
#let mx = m.x.map(v => zi.declare("mol L^-1")(v))
#let my = range(m.x.len()).map(i => zi.declare("mol L^-1 s^-1")(pm(m.y.at(i), m.yerr.at(i))))
#matches(regression.custom($v(S) = (V S)/(K_M + S)$, mx, my), m.ref.wls)
