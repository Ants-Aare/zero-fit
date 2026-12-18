// display.table for ordinary and weighted fits; table arguments pass through.
#import "/src/zero-fit.typ": *
#import "/tests/fixtures.typ"
#import "/src/lib/zero/src/zero.typ": zi
#set page(width: auto, height: auto, margin: .5em)

#let d = fixtures.quadratic
#grid(
  columns: 2,
  gutter: 1em,
  display.table(regression.quadratic(d.x, d.y)),
  display.table(regression.quadratic(d.x, d.y, xerr: d.xerr, yerr: d.yerr, x-unit: zi.s, y-unit: zi.m), omit-dof: false),

  display.table(regression.quadratic(d.x, d.y), omit-method: true),
  display.table(regression.quadratic(d.x, d.y), omit-dof: false, omit-method: true, omit-r-squared: true),

  display.table(
    regression.exponential(fixtures.exponential.x, fixtures.exponential.y, yerr: fixtures.exponential.yerr),
    stroke: none,
  ),
  display.table(
    regression.power(fixtures.power.x, fixtures.power.y),
    fill: (_, y) => if y == 0 { luma(230) },
  ),
)
