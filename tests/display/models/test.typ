// display.equation for every built-in model.
#import "/src/zero-fit.typ": *
#import "/tests/fixtures.typ"
#import "/src/lib/zero/src/zero.typ": zi
#set page(width: auto, height: auto, margin: .5em)

#let f = fixtures
- #display.equation(regression.quadratic(f.quadratic.x, f.quadratic.y))
- #display.equation(regression.polynomial(f.cubic.x, f.cubic.y, degree: 3))
- #display.equation(regression.exponential(
    f.exponential.x,
    f.exponential.y,
    x-unit: zi.s,
    y-unit: zi.declare("mol L^-1"),
  ))
- #display.equation(regression.exponential(f.exponential_negative.x, f.exponential_negative.y))
- #display.equation(regression.logarithmic(f.logarithmic.x, f.logarithmic.y))
- #display.equation(regression.power(f.power.x, f.power.y))
- #display.equation(regression.power(f.power.x, f.power.y, x-unit: zi.m, y-unit: zi.s))
