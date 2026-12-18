// A custom model in a lab-journal setting: Michaelis–Menten with lilaq.
#import "/src/zero-fit.typ": *
#import "/tests/fixtures.typ"
#import "/src/lib/zero/src/zero.typ": zi
#import "@preview/lilaq:0.6.0" as lq
#set page(width: auto, height: auto, margin: .5em)

#let d = fixtures.michaelis_menten
#let mm = regression.custom(
  $v(S) = (v_max S)/(K_M + S)$,
  d.x.map(zi.declare("mmol L^-1")),
  d.y,
  yerr: d.yerr,
  units: (v-max: "µmol min^-1", K-M: "mmol L^-1"),
)

#lq.diagram(
  width: 9cm,
  height: 6cm,
  xlabel: [$S$ in #zi.declare("mmol L^-1")()],
  ylabel: [$v$ in #zi.declare("µmol min^-1")()],
  legend: (position: bottom + right),
  lq.plot(d.x, d.y, yerr: d.yerr, stroke: none, label: [measured]),
  lq.plot(..map(mm, samples: 200, float: true), mark: none, label: [fit]),
)

#display.equation(mm)

#display.table(mm)

// a custom model without a left side and a rational function
#display.equation(regression.custom($a/(x + b)$, fixtures.rational.x, fixtures.rational.y))
