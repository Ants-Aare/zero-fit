// expect: polynomial degree must be an integer
#import "/src/zero-fit.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#regression.polynomial((1, 2, 3), (1, 2, 3), degree: 0)
