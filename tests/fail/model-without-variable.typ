// expect: does not contain the variable `x`
#import "/src/zero-fit.typ": *
#import "@preview/zero:0.7.1": zi
#regression.custom($y = A e^(-k t)$, (1, 2, 3), (1, 2, 3))
