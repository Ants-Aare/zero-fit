// expect: the level of a test is set with the `confidence` of the test, not of display.table
#import "/src/zero-fit.typ" as zfit
#zfit.display.table(zfit.test.t((1, 2, 3)), confidence: 99%)
