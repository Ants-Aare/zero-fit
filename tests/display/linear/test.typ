// display.equation for linear regressions: signs, units, uncertainties.
#import "/src/zero-fit.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#set page(width: auto, height: auto, margin: .5em)

#let x = (1, 2, 3, 4, 5, 6)
#let y = (2.9, 5.1, 7.2, 8.8, 11.1, 13.0)

- #display.equation(regression.linear(x, y))
- #display.equation(regression.linear(x, y.map(v => 8 - v)))
- #display.equation(regression.linear(x, y, yerr: 0.2, x-unit: zi.s, y-unit: zi.m))
- #display.equation(regression.linear(x, y, x-unit: zi.s, y-unit: zi.m), x: $t$, y: $s$, r-squared: false)
- #display.equation(regression.linear(x, y.map(v => v * 1e-6)))
- #display.equation(regression.linear(x, x.map(v => 2 * v + 1)))
- $ #display.equation(regression.linear(x, y)) $
