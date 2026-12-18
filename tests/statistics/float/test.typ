// `float: true`: every statistic as plain floats, otherwise zero-calc quantities.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#import "/src/lib/zero-calc/src/zero-calc.typ" as zcalc
#set page(width: auto, height: auto, margin: 1pt)

#let l = (12.1, 12.4, 11.9, 12.2, 12.4).map(zi.cm)
#let pairs = (
  (average, (l,)),
  (median, (l,)),
  (variance, (l,)),
  (std, (l,)),
  (standard-error, (l,)),
  (percentile, (l, 25%)),
  (weighted-average, (l.map(v => zcalc.add(v, zi.cm("0+-0.1"))),)),
  (covariance, (l, l)),
)
#for (f, args) in pairs {
  let plain = f(..args, float: true)
  assert.eq(type(plain), float, message: repr(f))
  close(plain, zcalc.to-float(f(..args)), what: repr(f))
  assert.ne(type(f(..args)), float)
}
#assert.eq(mode((1, 1, 2), float: true), (1.0,))
#assert.eq(type(correlation((1, 2, 3), (2, 4, 7), float: true)), float)
#assert.eq(type(correlation((1, 2, 3), (2, 4, 7))), content)

#let s = summary(l, float: true)
#for (key, value) in s {
  if key == "n" { assert.eq(value, 5) } else if key == "mode" { assert(value.all(v => type(v) == float)) } else {
    assert.eq(type(value), float, message: key)
  }
}
#close(s.average, 12.2)
#close(zcalc.to-float(summary(l).std), s.std)
