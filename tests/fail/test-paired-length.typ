// expect: must have the same length, got 3 and 2
#import "/src/zero-fit.typ" as zfit
#zfit.test.t((1, 2, 3), (2, 3), paired: true)
