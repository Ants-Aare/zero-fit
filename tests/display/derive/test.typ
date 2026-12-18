// Derivatives on display: equations with primes, tables, the curve with a confidence band.
#import "/src/zero-fit.typ" as zfit
#import "@preview/lilaq:0.6.0" as lq
#set page(width: auto, height: auto, margin: .5em)

#let height = zfit.regression.quadratic(
  (0, 0.2, 0.4, 0.6, 0.8, 1.0),
  (1.02, 2.73, 3.65, 3.84, 3.18, 1.88),
  x-unit: "s",
  y-unit: "m",
)
#let mm = zfit.regression.michaelis-menten(
  (0.5, 1, 2, 5, 10, 20),
  (0.82, 1.43, 2.25, 3.33, 3.97, 4.41),
  x-unit: "mmol L^-1",
  y-unit: "µmol min^-1",
)
#let growth = zfit.regression.logistic((0, 2, 4, 6, 8, 10, 12), (0.05, 0.14, 0.38, 0.85, 1.38, 1.66, 1.76))
#zfit.display.equation(zfit.derive(height), x: $t$, y: $h$) \
#zfit.display.equation(zfit.derive(height, order: 2), x: $t$, y: $h$) \
#zfit.display.equation(zfit.derive(mm)) \
#zfit.display.equation(zfit.derive(growth)) \
#zfit.display.equation(zfit.derive(zfit.regression.custom($y(t) = A e^(-k t) + c$, (0, 1, 2, 3, 4), (5.1, 3.2, 2.2, 1.6, 1.3))))

#grid(
  columns: 2,
  gutter: 1em,
  zfit.display.table(zfit.derive(height)), zfit.display.table(zfit.derive(mm), confidence: 95%),
)

#lq.diagram(
  width: 8cm,
  height: 5cm,
  ..zfit.display.plot(zfit.derive(mm), band: "confidence", label: none),
)
