// expect: the uncertainty of the integral is not defined: the function changes infinitely with a parameter
#import "/src/zero-fit.typ" as zfit
#zfit.integrate(zfit.regression.known.power(a: 1, b: -1), from: -2, to: -1)
