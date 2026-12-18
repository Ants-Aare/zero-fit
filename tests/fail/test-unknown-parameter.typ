// expect: the t-test has no parameter `pairs`
#import "/src/zero-fit.typ" as zfit
#zfit.test.t((1, 2, 3), (2, 3, 4), pairs: true)
