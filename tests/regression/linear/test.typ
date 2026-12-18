// Linear regression with lilaq: ordinary, weighted and effective variance.
#import "/src/zero-fit.typ": *
#import "/src/lib/zero/src/zero.typ": *
#import "@preview/suiji:0.5.1"
#import "@preview/lilaq:0.6.0" as lq
#set page(width: auto, height: auto, margin: .5em)

#let rng = suiji.gen-rng-f(42)
#let x = range(0, 100)
#let y = x.zip(suiji.random-f(rng, size: 100).at(1)).map(x => x.at(0) * 0.5 + (x.at(1) * 10))
#let yerr = (1,) * x.len()
#let xerr = (1,) * x.len()

#let reg = regression.linear(x, y, x-unit: zi.s, y-unit: zi.m)
#let reg2 = regression.linear(x, y, yerr: yerr)
#let reg3 = regression.linear(x, y, yerr: yerr, xerr: xerr)

#lq.diagram(
  width: 12cm,
  height: 8cm,
  legend: (position: top + left),
  lq.plot(x, y, yerr: yerr, xerr: xerr, stroke: none, mark-size: 2pt),
  lq.plot(label: display.equation(reg), ..map(reg, float: true), mark: none),
  lq.plot(label: [weighted], ..map(reg2, float: true), mark: none),
  lq.plot(label: [effective variance], ..map(reg3, float: true), mark: none),
)

#grid(
  columns: 3,
  column-gutter: 0.5em,
  display.table(reg), display.table(reg2), display.table(reg3),
)
