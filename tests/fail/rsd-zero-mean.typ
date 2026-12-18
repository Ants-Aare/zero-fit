// expect: the mean of the values is zero, so their relative standard deviation is not defined
#import "/src/zero-fit.typ" as zfit
#zfit.rsd((-1, 0, 1))
