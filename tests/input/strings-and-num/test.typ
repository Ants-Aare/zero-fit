// Strings like "1.2+-0.1" and zero numbers (num) as input.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#import "/src/lib/zero/src/zero.typ": num
#set page(width: auto, height: auto, margin: 1pt)

#let d = fixtures.linear
#let strings = range(d.x.len()).map(i => str(d.y.at(i)) + "+-" + str(d.yerr.at(i)))
#matches(regression.linear(d.x, strings), d.ref.wls)
#matches(regression.linear(d.x, strings.map(num)), d.ref.wls)
#matches(regression.linear(d.x.map(str), d.y.map(str)), d.ref.ols)

// content numbers
#matches(regression.linear(d.x, strings.map(s => num[#s])), d.ref.wls)

// asymmetric notation with exponent
#let r = regression.linear((1, 2, 3, 4), ("1.0e3", "2.1e3", "2.9e3", "4.0e3"))
#close(r.fit.values.a, 980)
