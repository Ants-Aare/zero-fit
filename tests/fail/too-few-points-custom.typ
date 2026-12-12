// expect: needs at least 4 data points
#import "/src/zero-fit.typ": *
#import "@preview/zero:0.7.1": zi
#regression.custom($y = a x^2 + b x + c$, (1, 2, 3), (1, 4, 9))
