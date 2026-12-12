// Linear regression against the closed-form formulas, shown as a table.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#set page(width: auto, height: auto, margin: .5em)

#let x = (1.0, 2.0, 3.0, 4.0, 5.0, 6.0)
#let y = (2.1, 3.9, 6.2, 7.8, 10.1, 12.2)
#let n = x.len()
#let mx = x.sum() / n
#let my = y.sum() / n
#let sxx = x.map(v => calc.pow(v - mx, 2)).sum()
#let sxy = x.zip(y).map(((a, b)) => (a - mx) * (b - my)).sum()
#let a = sxy / sxx
#let b = my - a * mx
#let s2 = x.zip(y).map(((u, v)) => calc.pow(v - a * u - b, 2)).sum() / (n - 2)
#let aerr = calc.sqrt(s2 / sxx)
#let berr = calc.sqrt(s2 * (1 / n + mx * mx / sxx))

#let r = regression.linear(x, y)
#close(r.fit.values.a, a, rtol: 1e-12)
#close(r.fit.values.b, b, rtol: 1e-12)
#close(r.fit.errors.a, aerr, rtol: 1e-10)
#close(r.fit.errors.b, berr, rtol: 1e-10)

// weighted with equal σ: same line, uncertainties σ/√Sxx
#let w = regression.linear(x, y, yerr: 0.2)
#close(w.fit.values.a, a, rtol: 1e-12)
#close(w.fit.errors.a, 0.2 / calc.sqrt(sxx), rtol: 1e-10)

#table(
  columns: 3,
  [], [closed form], [zero-fit],
  $a$, [#calc.round(a, digits: 6) ± #calc.round(aerr, digits: 6)], r.a,
  $b$, [#calc.round(b, digits: 6) ± #calc.round(berr, digits: 6)], r.b,
)
