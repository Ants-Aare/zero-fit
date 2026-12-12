// display.plot: data points with error bars + line for lilaq, spread into lq.diagram.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#import "@preview/lilaq:0.6.0" as lq
#set page(width: auto, height: auto, margin: .5em)

#let xs = (1, 2, 3, 4, 5, 6)
#let fast = regression.linear(xs, (2.1, 4.2, 5.8, 8.1, 9.9, 12.2))
#let slow = regression.linear(xs, (1.0, 2.1, 2.9, 4.2, 5.0, 6.1), yerr: (1.0, 2.1, 2.9, 4.2, 5.0, 6.1).map(x => (
  x * 0.1
)))
#let decay = regression.exponential((0, 1, 2, 3, 4, 5), (5.1, 3.0, 1.9, 1.1, 0.68, 0.43), yerr: 0.1)

// an array of plot objects: data and line, plus the table if asked for
#assert.eq(type(display.plot(fast)), array)
#assert.eq(display.plot(fast).len(), 2)
#assert.eq(display.plot(fast, info-table: (:)).len(), 3)
// the line runs over the data range, or `domain`, with `samples` points
#let line = display.plot(fast, samples: 7, domain: (0, 12)).at(1)
#assert.eq(line.x, (0.0, 2.0, 4.0, 6.0, 8.0, 10.0, 12.0))
#close(line.y.at(1), 2 * fast.fit.values.a + fast.fit.values.b)
// the first plot holds the data, with the uncertainties as error bars
#assert.eq(display.plot(fast).first().x, fast.fit.data.x)
#assert.eq(display.plot(decay).first().yerr.p, (0.1,) * 6)
#assert.eq(display.plot(decay, data: (yerr: none)).first().yerr, none)
// a dictionary label passes options to display.equation
#assert.eq(display.plot(fast, label: (r-squared: false)).at(1).label, display.equation(fast, r-squared: false))
// float results work too
#assert.eq(display.plot(regression.linear(xs, (2.1, 4.2, 5.8, 8.1, 9.9, 12.2), float: true)).len(), 2)

#lq.diagram(
  width: 9cm,
  legend: (position: top + left),
  ..display.plot(fast, color: red),
  ..display.plot(slow, color: blue, label: [slow], line: (stroke: (dash: "dashed")), data: (mark: "x")),
)

#lq.diagram(
  width: 10cm,
  height: 6cm,
  legend: (position: bottom + left),
  ..display.plot(decay, label: none, info-table: (position: top + right)),
)

#lq.diagram(
  width: 10cm,
  height: 6cm,
  ..display.plot(decay, info-table: (position: bottom + left, args: (stroke: none, fill: luma(240)))),
)
