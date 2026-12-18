// The models for biology and chemistry: exact data gives back the parameters, noisy data starts well without guesses.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": close, same-unit, unit-of
#import "/src/lib/zero/src/zero.typ": zi
#set page(width: auto, height: auto, margin: 1pt)

#let recovers(reg, expected, rtol: 1e-6) = {
  for (name, value) in expected {
    close(reg.fit.values.at(name), value, rtol: rtol, atol: 1e-9, what: reg.model + " " + name)
  }
}

// Michaelis–Menten
#let s = (0.25, 0.5, 1, 2, 4, 8, 16)
#recovers(regression.michaelis-menten(s, s.map(x => 12 * x / (3 + x))), (V-max: 12, K-M: 3))
#let mm = regression.michaelis-menten((0.5, 1, 2, 4, 8, 16), (2.0038, 3.4167, 4.9069, 6.799, 7.9585, 8.8424))
#recovers(mm, (V-max: 10, K-M: 2), rtol: 0.05)
#let mmu = regression.michaelis-menten(s.map(zi.declare("mmol L^-1")), s.map(x => 12 * x / (3 + x)).map(zi.declare("mol s^-1")))
#assert(same-unit(unit-of(mmu.V-max), unit-of(zi.declare("mol s^-1")(1))))
#assert(same-unit(unit-of(mmu.K-M), unit-of(zi.declare("mmol L^-1")(1))))

// dose–response: rising, falling, log doses
#let doses = (0.01, 0.03, 0.1, 0.3, 1, 3, 10, 30, 100)
#let hill(d, b, t, ec, n) = b + (t - b) / (1 + calc.pow(ec / d, n))
#recovers(regression.dose-response(doses, doses.map(d => hill(d, 5, 95, 0.8, 1.3))), (bottom: 5, top: 95, ec50: 0.8, hill: 1.3))
#recovers(regression.dose-response(doses, doses.map(d => hill(d, 100, 2, 4, 0.9))), (bottom: 100, top: 2, ec50: 4, hill: 0.9))
#let log-doses = doses.map(d => calc.log(d))
#let lg = regression.dose-response(log-doses, doses.map(d => hill(d, 5, 95, 0.8, 1.3)), log-dose: true)
#recovers(lg, (bottom: 5, top: 95, log-ec50: calc.log(0.8), hill: 1.3))
#let dr = regression.dose-response(doses, (6.1149, 7.6454, 13.1705, 26.1452, 51.1269, 72.4553, 87.8392, 90.3032, 93.4185))
#recovers(dr, (bottom: 5, top: 95, ec50: 1, hill: 1), rtol: 0.1)

// logistic, rising and falling
#let t = range(0, 22, step: 2)
#recovers(regression.logistic(t, t.map(x => 1.5 / (1 + calc.exp(-0.7 * (x - 8))))), (K: 1.5, r: 0.7, x0: 8))
#recovers(regression.logistic(t, t.map(x => 2 / (1 + calc.exp(0.4 * (x - 12))))), (K: 2, r: -0.4, x0: 12))
#let lo = regression.logistic(t, (0.0079, 0.0207, 0.0543, 0.1361, 0.3204, 0.5969, 0.8688, 1.0591, 1.0973, 1.1756, 1.2005))
#recovers(lo, (K: 1.2, r: 0.5, x0: 10), rtol: 0.05)

// Gompertz
#let g = range(0, 26, step: 2)
#let gompertz-curve(x, a, mu, lambda) = a * calc.exp(-calc.exp(mu * calc.e / a * (lambda - x) + 1))
#recovers(regression.gompertz(g, g.map(x => gompertz-curve(x, 6, 0.8, 3))), (A: 6, mu: 0.8, lambda: 3))
#let go = regression.gompertz(g, (0.0019, 0.1187, 0.8975, 2.303, 3.8105, 4.6266, 5.2531, 5.8305, 5.5973, 6.0241, 6.0048, 5.946, 6.047))
#recovers(go, (A: 6, mu: 0.8, lambda: 3), rtol: 0.1)

// Gaussian: peak, dip on a baseline, σ always positive
#let w = range(440, 562, step: 8)
#let bell(x, a, mu, sigma) = a * calc.exp(-calc.pow(x - mu, 2) / (2 * sigma * sigma))
#recovers(regression.gaussian(w, w.map(x => bell(x, 0.8, 500, 20))), (A: 0.8, mu: 500, sigma: 20))
#recovers(regression.gaussian(w, w.map(x => 1 - bell(x, 0.6, 490, 15)), offset: true), (A: -0.6, mu: 490, sigma: 15, y0: 1))
#let negative = regression.gaussian(w, w.map(x => bell(x, 0.8, 500, 20)), guess: (sigma: -25))
#assert(negative.fit.values.sigma > 0)
#let ga = regression.gaussian(w, (0.0595, 0.0789, 0.1206, 0.2059, 0.346, 0.5247, 0.7176, 0.821, 0.852, 0.6914, 0.5235, 0.3436, 0.1996, 0.1257, 0.0735, 0.0586), offset: true)
#recovers(ga, (A: 0.8, mu: 500, sigma: 20, y0: 0.05), rtol: 0.1)

// guesses, `float`, weights and the float API work as for the other models
#recovers(regression.michaelis-menten(s, s.map(x => 12 * x / (3 + x)), guess: (K-M: 50)), (V-max: 12, K-M: 3))
#assert.eq(type(regression.logistic(t, t.map(x => 1.5 / (1 + calc.exp(-0.7 * (x - 8)))), float: true).K), float)
#assert.eq(regression.michaelis-menten((0.5, 1, 2, 4, 8, 16), (2.0, 3.4, 4.9, 6.8, 8.0, 8.8), yerr: 0.2).method, "weighted least squares")
#assert.eq(type(floats.regression.gaussian(w, w.map(x => bell(x, 0.8, 500, 20))).mu), float)
