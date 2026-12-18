// expect: `xerr`, `yerr`, `x-unit` and `y-unit` are for measured points
#import "/src/zero-fit.typ" as zfit
#zfit.integrate(zfit.regression.linear((1, 2, 3), (1, 2, 4)), yerr: 0.1)
