// expect: a regression without data needs `from` and `to` to integrate
#import "/src/zero-fit.typ" as zfit
#zfit.integrate(zfit.regression.known.linear(a: 1, b: 2))
