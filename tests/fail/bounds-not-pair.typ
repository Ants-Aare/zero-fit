// expect: the bounds of `b` must be a pair
#import "/src/zero-fit.typ": *
#regression.linear((1, 2, 3), (1, 2, 4), bounds: (b: 0))
