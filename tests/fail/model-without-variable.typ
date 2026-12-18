// expect: does not contain the variable `x`
#import "/src/zero-fit.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#regression.custom($y = A e^(-k t)$, (1, 2, 3), (1, 2, 3))
