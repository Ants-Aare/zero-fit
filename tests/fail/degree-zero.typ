// expect: polynomial degree must be an integer
#import "/src/zero-fit.typ": *
#import "@preview/zero:0.7.1": zi
#regression.polynomial((1, 2, 3), (1, 2, 3), degree: 0)
