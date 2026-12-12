// expect: could not evaluate the model
#import "/src/zero-fit.typ": *
#import "@preview/zero:0.7.1": zi
#regression.custom($y = a ln(-x)$, (1, 2, 3), (1, 2, 3))
