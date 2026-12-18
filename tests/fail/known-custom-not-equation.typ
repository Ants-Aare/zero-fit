// expect: the model must be a math equation like $y = a x + b$, got "linear"
#import "/src/zero-fit.typ" as zfit
#zfit.regression.known.custom("linear", a: 1, b: 2)
