// display.plot with excluded points: lighter shade of the data color, toggles.
#import "/src/zero-fit.typ": *
#import "@preview/lilaq:0.6.0" as lq
#set page(width: auto, height: auto, margin: .5em)

#let x = (0, 1, 2, 3, 4, 5, 6, 7)
#let y = (0.02, 0.21, 0.39, 0.62, 0.79, 0.93, 0.98, 1.01)
#let a = regression.linear(x, y, yerr: 0.03, exclude: (from: 5))
#let b = regression.linear(x, y.map(v => 0.6 * v), exclude: (0, x => x > 5.5))
#let small = (width: 5cm, height: 3.5cm, legend: none)

#lq.diagram(..small, ..display.plot(a), ..display.plot(b))
#lq.diagram(..small, ..display.plot(a, color: red), ..display.plot(b, color: blue, excluded: (mark: "x")))
#lq.diagram(..small, ..display.plot(a, show-excluded: false), ..display.plot(b, show-data: false))
#lq.diagram(..small, ..display.plot(a, excluded: (color: green)), ..display.plot(b, data: (color: purple)))

// the line spans all points, the excluded ones too, plus 5% of that range on each side
#let line-x = display.plot(a).last().x
#assert(calc.abs(line-x.first() + 0.35) < 1e-9 and calc.abs(line-x.last() - 7.35) < 1e-9, message: repr((line-x.first(), line-x.last())))
