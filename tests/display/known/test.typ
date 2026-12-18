// A regression from known parameters: equation, tables without the rows it has no data for, the
// curve alone over its domain, with a confidence band from dof.
#import "/src/zero-fit.typ" as zfit
#import "@preview/lilaq:0.6.0" as lq
#set page(width: auto, height: auto, margin: .5em)

#let reg = zfit.regression.known.linear(a: "-0.251+-0.01", b: "0.00419+-0.000452")
#let mm = zfit.regression.known.michaelis-menten(V-max: "4.9+-0.2",
  K-M: "2.1+-0.3",
  x-unit: "mmol L^-1",
  y-unit: "µmol min^-1",
  domain: (0, 20),
  dof: 6,
  r-squared: 0.993,
)
#zfit.display.equation(reg) \
#zfit.display.equation(mm) \
#zfit.display.equation(reg, confidence: (k: 2))

#grid(
  columns: 3,
  gutter: 1em,
  zfit.display.table(reg),
  zfit.display.table(mm, omit-dof: false),
  zfit.display.table(mm, confidence: 95%),
)

#lq.diagram(
  width: 8cm,
  height: 5cm,
  ..zfit.display.plot(mm, band: "confidence", label: none),
  ..zfit.display.plot(reg, domain: (0, 20), label: none),
)
