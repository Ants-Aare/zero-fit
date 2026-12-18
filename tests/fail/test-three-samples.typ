// expect: the t-test compares one or two samples, got 3
#import "/src/zero-fit.typ" as zfit
#zfit.test.t((1, 2, 3), (2, 3, 4), (3, 4, 5))
