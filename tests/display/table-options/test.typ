// display.table: options for the parameters (`values`) and for R² (`r-squared`).
#import "/src/zero-fit.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#set page(width: auto, height: auto, margin: .5em)

#let reg = regression.linear((1, 2, 3, 4, 5).map(zi.s), (
  "2.1+-0.2",
  "3.9+-0.2",
  "6.2+-0.3",
  "7.8+-0.3",
  "10.1+-0.3",
).map(zi.m))
#grid(
  columns: 3,
  gutter: 1em,
  display.table(reg),
  display.table(
    reg,
    values: (show-error: false, show-units: false),
    r-squared: (round: (precision: 2)),
  ),
  display.table(
    reg,
    values: (round: (uncertainty-precision: 1), uncertainty-mode: "compact"),
    r-squared: (round: (mode: "figures", precision: 6), decimal-separator: ","),
    stroke: none,
  ),
)
