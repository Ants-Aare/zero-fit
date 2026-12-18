// expect: anova needs at least two groups, got 1
#import "/src/zero-fit.typ" as zfit
#zfit.test.anova((1, 2, 3))
