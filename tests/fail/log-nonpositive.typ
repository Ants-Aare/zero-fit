// expect: logarithmic regression needs all x values to be positive
#import "/src/zero-fit.typ": *
#import "@preview/zero:0.7.1": zi
#regression.logarithmic((0, 1, 2), (1, 2, 3))
