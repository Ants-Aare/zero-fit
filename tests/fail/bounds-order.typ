// expect: the lower bound of `b` must be below the upper one
#import "/src/zero-fit.typ": *
#regression.linear((1, 2, 3), (1, 2, 4), bounds: (b: (2, 1)))
