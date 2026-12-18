// expect: the `confidence` of a test must be a level like 95%
#import "/src/zero-fit.typ" as zfit
#zfit.test.t((1, 2, 3), confidence: (k: 2))
