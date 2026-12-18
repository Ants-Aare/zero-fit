// expect: `covariance` must be a 2 × 2 array of numbers
#import "/src/zero-fit.typ" as zfit
#import "@preview/lilaq:0.6.0" as lq
#zfit.regression.known.linear(a: 1, b: 2, covariance: ((1, 0),))
