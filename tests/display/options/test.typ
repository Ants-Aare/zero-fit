// display.equation options: show-error, show-units and zero arguments.
#import "/src/zero-fit.typ": *
#set page(width: auto, height: auto, margin: .5em)

#let reg = regression.linear((0, 1, 2, 3, 4, 5), (1.1, 3.4, 5.6, 8.1, 10.3, 12.4), x-unit: "s", y-unit: "m")
#let text-of(it) = {
  if type(it) == str { return it }
  if it.has("text") { return text-of(it.text) }
  if it.has("children") { return it.children.map(text-of).join() }
  if it.has("body") { return text-of(it.body) }
  ""
}

- #display.equation(reg)
- #display.equation(reg, show-error: false)
- #display.equation(reg, show-units: false)
- #display.equation(reg, show-error: false, show-units: false, r-squared: false)
- #display.equation(reg, round: (uncertainty-precision: 1))
- #display.equation(reg, uncertainty-mode: "compact")
- #display.equation(reg, exponent: (fixed: -3))
- #display.equation(reg, decimal-separator: ",")
- custom: #display.equation(regression.custom($v(S) = (V S)/(K + S)$, (0.5, 1, 2, 4, 8), (3.3, 5.0, 6.7, 8.0, 8.9)), show-error: false, round: (precision: 3))

// a value near zero with a normal uncertainty keeps a sensible exponent
- #display.equation(regression.linear((1, 2, 3, 4, 5, 6), (1.0, 2.1, 2.9, 4.2, 5.0, 6.1)))
