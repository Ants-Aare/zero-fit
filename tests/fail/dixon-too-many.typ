// expect: Dixon's Q test is for 3 to 10 values, got 11. Use Grubbs's test for more.
#import "/src/zero-fit.typ" as zfit
#zfit.test.dixon(range(11))
