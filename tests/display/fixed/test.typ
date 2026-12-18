// Fixed parameters: marked in the table, exact in the equation.
#import "/src/zero-fit.typ": *
#set page(width: auto, height: auto, margin: .5em)

#let origin = regression.linear((1, 2, 3, 4, 5, 6), (2.9, 5.1, 7.0, 8.8, 11.2, 13.1), fix: (b: 0))
#let dr = regression.dose-response((0.01, 0.03, 0.1, 0.3, 1, 3, 10, 30, 100), (6.1, 7.6, 13.2, 26.1, 51.1, 72.5, 87.8, 90.3, 93.4), fix: (bottom: 0, top: 100))
#grid(columns: 3, gutter: 1em, display.table(origin, omit-dof: false), display.table(dr), { set text(lang: "de"); display.table(origin) })
#display.equation(origin, show-error: true)
