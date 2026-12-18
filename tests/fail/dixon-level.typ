// expect: Dixon's Q test has critical values for 90%, 95% and 99%, got 97.5%
#import "/src/zero-fit.typ" as zfit
#zfit.test.dixon((1, 2, 3, 10), confidence: 97.5%)
