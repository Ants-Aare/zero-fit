// display.table with the result of zfit.summary: quantities, floats, single values, entries left out.
#import "/src/zero-fit.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#set page(width: auto, height: auto, margin: .5em)

#let l = (12.1, 12.4, 11.9, 12.2, 12.4).map(zi.cm)
#let short = summary(l)
#for key in ("mode", "percentile-25", "percentile-75", "percentile-95") { let _ = short.remove(key) }
#grid(
  columns: 3,
  gutter: 1em,
  display.table(summary(l)),
  display.table(summary(l, float: true), stroke: none),
  display.table(summary((3, 1, 1, 3, 2)), values: (round: (precision: 2))),
  display.table(summary((zi.s(3),))),
  display.table(short, values: (show-error: false)),
)
