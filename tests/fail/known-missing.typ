// expect: the value of `b` is missing: the parameters of the linear model are `a`, `b`
#import "/src/zero-fit.typ" as zfit
#import "@preview/lilaq:0.6.0" as lq
#zfit.regression.known.linear(a: 1)
