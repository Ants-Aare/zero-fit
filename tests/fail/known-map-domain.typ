// expect: a regression without data needs a `domain` to sample
#import "/src/zero-fit.typ" as zfit
#import "@preview/lilaq:0.6.0" as lq
#zfit.map(zfit.regression.known.linear(a: 1, b: 2))
