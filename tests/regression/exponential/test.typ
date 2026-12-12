#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#set page(width: auto, height: auto, margin: 1pt)

#let d = fixtures.exponential
#matches(regression.exponential(d.x, d.y), d.ref.ols)
#matches(regression.exponential(d.x, d.y, yerr: d.yerr), d.ref.wls)
#matches(regression.exponential(d.x, d.y, xerr: d.xerr, yerr: d.yerr), d.ref.ev)

// negative amplitude, growing
#let n = fixtures.exponential_negative
#matches(regression.exponential(n.x, n.y), n.ref.ols)

// a direct fit, not the biased linearised one: the result must differ from
// fitting ln(y) with a straight line
#let lin = regression.linear(d.x, d.y.map(calc.ln))
#assert(calc.abs(lin.fit.values.a - d.ref.ols.values.at(1)) > 1e-4)

// y values of mixed sign still fit (no logarithm needed)
#let xs = range(8).map(x => x / 2)
#let ys = xs.map(x => 2 * calc.exp(0.4 * x) - 2.5)
#let m = regression.exponential(xs, ys.map(y => y + 2.5 - 2.5))
#assert(m.fit.r-squared > 0.9)
