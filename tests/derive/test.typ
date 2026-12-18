// zfit.derive: the derivative of a regression as a regression, checked against the derivatives by hand.
#import "/src/zero-fit.typ": *
#import "/src/zero-fit.typ" as zfit
#import "/tests/util.typ": close, same-unit, unit-of
#import "/src/lib/zero/src/zero.typ": zi
#let read = impl.utility.read-value

// a quadratic becomes a line: 2a x + b, with the covariance J C Jᵀ (J = diag(2, 1) on a, b)
#let reg = regression.quadratic((0, 0.2, 0.4, 0.6, 0.8, 1.0).map(zi.s), (1.02, 2.73, 3.65, 3.84, 3.18, 1.88).map(zi.m))
#let (a, b, c) = reg.fit.params
#let cov = reg.fit.covariance
#let v = derive(reg)
#assert.eq((v.model, v.fit.names), ("linear", ("a", "b")))
#close(v.fit.values.a, 2 * a)
#close(v.fit.values.b, b)
#close(v.fit.covariance.at(0).at(0), 4 * cov.at(0).at(0))
#close(v.fit.covariance.at(0).at(1), 2 * cov.at(0).at(1))
#close(v.fit.covariance.at(1).at(1), cov.at(1).at(1))
#assert.eq((v.dof, v.fit.x-range, v.fit.data.x), (reg.dof, reg.fit.x-range, ()))
// units: y per x, so the slope of a height is a speed and its slope an acceleration
#assert(same-unit(unit-of(v.b), unit-of(zi.declare("m s^-1")(1))))
#assert(same-unit(unit-of(v.a), unit-of(zi.declare("m s^-2")(1))))
// map: the slope at a point with its uncertainty
#let (_, s) = map(v, x: 0.5)
#close(read(s.first()).float, 2 * a * 0.5 + b)
#close(read(s.first()).uncertainty, calc.sqrt(cov.at(0).at(0) + 2 * cov.at(0).at(1) + cov.at(1).at(1)), rtol: 1e-6)
// higher derivatives: the constant 2a, then 0
#let acceleration = derive(reg, order: 2)
#assert.eq(acceleration.model, "constant")
#close(acceleration.fit.values.a, 2 * a)
#assert.eq(derive(acceleration).fit.values.a, 0.0)
#assert.eq(derive(reg, order: 3).fit.params, (0.0,))

// an exponential stays one: a b e^(b x); a power law: a b x^(b − 1)
#let decay = regression.exponential((0, 10, 20, 30), (1.00, 0.62, 0.37, 0.23), yerr: 0.02, x-unit: zi.s)
#let rate = derive(decay)
#let (a, b) = decay.fit.params
#assert.eq(rate.model, "exponential")
#close(rate.fit.values.a, a * b)
#close(rate.fit.values.b, b)
#let c = decay.fit.covariance
#close(rate.fit.covariance.at(0).at(0), b * b * c.at(0).at(0) + 2 * a * b * c.at(0).at(1) + a * a * c.at(1).at(1), rtol: 1e-9)
#let power = regression.power((1, 2, 3, 4), (3.1, 2.1, 1.75, 1.5))
#let (a, b) = power.fit.params
#close(derive(power).fit.values.a, a * b)
#close(derive(power).fit.values.b, b - 1)

// other models keep their parameters: Michaelis–Menten V K / (K + S)², slopes with their uncertainty
#let mm = regression.michaelis-menten((0.5, 1, 2, 5, 10, 20), (0.82, 1.43, 2.25, 3.33, 3.97, 4.41))
#let dmm = derive(mm)
#let (V, K) = mm.fit.params
#let c = mm.fit.covariance
#assert.eq((dmm.model, dmm.fit.names), ("custom", ("V-max", "K-M")))
#let (_, s) = map(dmm, x: 2)
#close(read(s.first()).float, V * K / calc.pow(K + 2, 2), rtol: 1e-12)
#let (gv, gk) = (K / calc.pow(K + 2, 2), V * (2 - K) / calc.pow(K + 2, 3))
#close(read(s.first()).uncertainty, calc.sqrt(gv * gv * c.at(0).at(0) + 2 * gv * gk * c.at(0).at(1) + gk * gk * c.at(1).at(1)), rtol: 1e-5)

// parameters that drop out are left out: a ln x + b → a / x, A e^(−k t) + c → −A k e^(−k t)
#let log = derive(regression.logarithmic((1, 2, 3, 4), (0.1, 1.5, 2.3, 2.8)))
#assert.eq(log.fit.names, ("a",))
#let (_, s) = map(log, x: 2, float: true)
#close(s.first(), log.fit.values.a / 2)
#let custom = regression.custom($y(t) = A e^(-k t) + c$, (0, 1, 2, 3, 4), (5.1, 3.2, 2.2, 1.6, 1.3))
#let d = derive(custom)
#assert.eq(d.fit.names, ("A", "k"))
#let (A, k, _) = custom.fit.params
#let (_, s) = map(d, x: 1.5, float: true)
#close(s.first(), -A * k * calc.exp(-k * 1.5), rtol: 1e-12)
#let (_, s2) = map(derive(custom, order: 2), x: 1.5, float: true)
#close(s2.first(), A * k * k * calc.exp(-k * 1.5), rtol: 1e-12)
// a derivative without x (the slope of a custom line) is a constant
#let flat = derive(regression.custom($y = m x + n$, (1, 2, 3), (2, 4.1, 5.9)))
#assert.eq(flat.fit.names, ("m",))
#close(map(flat, x: (0, 7), float: true).at(1).at(1), flat.fit.values.m)

// fixed parameters: the derivative of what is fixed stays fixed
#let through-origin = regression.linear((1, 2, 3), (2, 4.1, 5.9), fix: (b: 0))
#assert.eq(derive(through-origin).fit.fixed, ())
#let fixed-slope = regression.linear((1, 2, 3), (2, 4.1, 5.9), fix: (a: 2))
#assert.eq(derive(fixed-slope).fit.fixed, ("a",))

// known parameters and plain floats
#let k = derive(regression.known.michaelis-menten(V-max: 5, K-M: 2))
#close(map(k, x: 2, float: true).at(1).first(), 5 * 2 / 16)
#let f = floats.derive(reg)
#close(f.a, 2 * reg.fit.params.at(0))
#assert(type(f.uncertainties.a) == float)
