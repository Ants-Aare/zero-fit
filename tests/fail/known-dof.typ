// expect: must be none or a positive number of degrees of freedom
#import "/src/zero-fit.typ" as zfit
#import "@preview/lilaq:0.6.0" as lq
#zfit.regression.known.linear(a: 1, b: 2, dof: 0)
