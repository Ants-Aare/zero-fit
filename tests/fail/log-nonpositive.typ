// expect: logarithmic regression needs all x values to be positive
#import "/src/zero-fit.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#regression.logarithmic((0, 1, 2), (1, 2, 3))
