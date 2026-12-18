// expect: the function is not finite at x = 0
#import "/src/zero-fit.typ" as zfit
#zfit.integrate(zfit.regression.known.custom($y = a / x$, a: 1), from: -1, to: 1)
