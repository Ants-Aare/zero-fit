// `confidence` in display.table and display.equation: the uncertainties are replaced by the interval, the table says which.
#import "/src/zero-fit.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#set page(width: auto, height: auto, margin: .5em)

#let r = regression.linear((1, 2, 3, 4, 5).map(zi.s), ("2.1+-0.2", "3.9+-0.2", "6.2+-0.3", "7.8+-0.3", "10.1+-0.3").map(zi.m))
#let s = summary((12.1, 12.4, 11.9, 12.2, 12.4).map(zi.cm))
#grid(
  columns: 3,
  gutter: 1em,
  display.table(r, confidence: 95%),
  display.table(r, confidence: (level: 99%, distribution: "normal")),
  display.table(r, confidence: (k: 2)),
  display.table(r, confidence: (sigma: 3)),
  display.table(s, confidence: 95%),
  { set text(lang: "de"); display.table(r, confidence: 95%) },
)

#display.equation(r) \
#display.equation(r, confidence: 95%) \
#display.equation(r, confidence: 95%, show-error: false) \
#display.equation(r, confidence: (k: 2), show-units: false)
