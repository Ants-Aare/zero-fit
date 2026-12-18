// expect: `alternative` must be "two-sided", "less" or "greater"
#import "/src/zero-fit.typ" as zfit
#zfit.test.t((1, 2, 3), alternative: "bigger")
