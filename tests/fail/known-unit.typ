// expect: is in "m", but with x-unit and y-unit the model gives it the unit "m s^-1"
#import "/src/zero-fit.typ" as zfit
#import "@preview/lilaq:0.6.0" as lq
#import "/src/lib/zero/src/zero.typ": zi
#zfit.regression.known.linear(a: zi.m(2), b: 1, x-unit: zi.s, y-unit: zi.m)
