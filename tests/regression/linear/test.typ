#import "/src/zero-fit.typ": *
// #import "/src/lib/zero-calc/src/zero-calc.typ": *
#import "/src/lib/zero-calc/src/lib/zero/src/zero.typ": *
#import "@preview/suiji:0.5.1"
#import "@preview/lilaq:0.6.0"
#set page(width: auto, height: auto, margin: .5em)

#let rng = suiji.gen-rng-f(42)
#let x = range(0, 100)
#let y = x.zip(suiji.random-f(rng, size: 100).at(1)).map(x => x.at(0) * 0.5 + (x.at(1) * 10))
#let yerr = (1,) * x.len()
#let xerr = (1,) * x.len()

#let reg = regression.linear(x, y, x-unit: zi.m, y-unit: zi.s())
#let reg2 = regression.linear(x, y, yerr: yerr)
#let reg3 = regression.linear(x, y, yerr: yerr, xerr: xerr)

// #solve.linear(reg, x: 100)

#lilaq.diagram(
  width: 12cm,
  height: 8cm,
  lilaq.plot(
    x,
    y,
    yerr: yerr,
    xerr: xerr,
    stroke: none,
  ),
  lilaq.plot(
    label: display.linear(reg),
    ..map.linear(reg, x: (0, 100)),
    mark: none,
  ),
  lilaq.plot(
    ..map.linear(reg2, x: (0, 100)),
    mark: none,
  ),
  lilaq.plot(
    ..map.linear(reg3, x: (0, 100)),
    mark: none,
  ),
)



#grid(
  columns: 2,
  column-gutter: 0.5em,
  display.linear-result(reg), display.linear-result(reg2),
)
