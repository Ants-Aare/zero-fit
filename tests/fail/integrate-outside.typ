// expect: the bounds of the integral must be within the measured x range, from 1 to 3
#import "/src/zero-fit.typ" as zfit
#zfit.integrate((1, 2, 3), (1, 2, 3), to: 4)
