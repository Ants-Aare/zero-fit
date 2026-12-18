// Statistics on zero quantities: units, conversion, inputs.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#import "/src/lib/zero/src/zero.typ": zi, num
#import "/src/lib/zero-calc/src/zero-calc.typ" as zcalc
#set page(width: auto, height: auto, margin: 1pt)

#let f = zcalc.to-float
#let x = fixtures.stats_odd.x
#let r = fixtures.stats_odd.ref
#let m = unit-of(zi.m())

// quantities: same numbers, units carried through
#let q = x.map(zi.m)
#close(f(average(q)), r.mean, rtol: 1e-12)
#assert(same-unit(unit-of(average(q)), m))
#assert(same-unit(unit-of(median(q)), m))
#assert(same-unit(unit-of(std(q)), m))
#assert(same-unit(unit-of(impl.statistics.standard-error(q)), m))
#assert(same-unit(unit-of(percentile(q, 25%)), m))
#assert(same-unit(unit-of(impl.statistics.mode(q).first()), m))
#assert(same-unit(unit-of(variance(q)), unit-of(zi.declare("m^2")())))
#close(f(variance(q)), r.variance, rtol: 1e-12)

// `unit` for plain numbers
#assert(same-unit(unit-of(average(x, unit: zi.m)), m))
#assert(same-unit(unit-of(average(x, unit: "m")), m))

// mixed units are converted to the first, or to `unit`
#let mixed = x.enumerate().map(((i, v)) => if calc.even(i) { zi.m(v) } else { zi.cm(v * 100) })
#close(f(average(mixed)), r.mean, rtol: 1e-12)
#close(f(std(mixed)), r.std, rtol: 1e-12)
#let in-mm = average(q, unit: zi.mm)
#close(f(in-mm), r.mean * 1000, rtol: 1e-12)
#assert(same-unit(unit-of(in-mm), unit-of(zi.mm())))

// covariance unit is the product
#let cov = impl.statistics.covariance(x.map(zi.s), x.map(zi.m))
#assert(same-unit(unit-of(cov), unit-of(zi.declare("m s")())))
#close(f(cov), r.variance, rtol: 1e-12)
// correlation is a pure number
#assert.eq(unit-of(impl.statistics.correlation(x.map(zi.s), x.map(zi.m))), none)

// strings (decimal point or comma), zero numbers, zero-calc results
#close(f(average(x.map(str))), r.mean, rtol: 1e-12)
#close(f(average(x.map(v => str(v).replace(".", ",")))), r.mean, rtol: 1e-12)
#close(f(average(x.map(v => num(v)))), r.mean, rtol: 1e-12)
#close(f(average(x.map(v => zcalc.mul(zi.m(v), zcalc.const(1))))), r.mean, rtol: 1e-12)

// uncertainties in the values: ignored by mean, used by weighted-mean
#let with-err = x.map(v => zi.m(str(v) + "+-0.5"))
#close(f(average(with-err)), r.mean, rtol: 1e-12)
#close(zcalc.to-uncertainty(average(with-err)), r.standard-error, rtol: 1e-12)
#close(zcalc.to-uncertainty(weighted-average(with-err)), 0.5 / calc.sqrt(x.len()), rtol: 1e-12)
#assert(same-unit(unit-of(weighted-average(with-err)), m))
// uncertainties as quantities are converted: 50 cm = 0.5 m
#close(zcalc.to-uncertainty(weighted-average(q, errors: zi.cm(50))), 0.5 / calc.sqrt(x.len()), rtol: 1e-12)

// results feed into zero-calc: relative standard deviation
#let rsd = zcalc.div(std(q), average(q))
#close(f(rsd), r.std / r.mean, rtol: 1e-9)
#assert.eq(unit-of(rsd), none)
