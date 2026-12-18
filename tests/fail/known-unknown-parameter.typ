// expect: `parameters` has an entry for `c`, but the parameters of the model are `a`, `b`
#import "/src/zero-fit.typ" as zfit
#import "@preview/lilaq:0.6.0" as lq
#zfit.regression.known.linear(a: 1, b: 2, c: 3)
