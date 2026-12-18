// expect: power regression needs all x values to be positive
#import "/src/zero-fit.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#regression.power((-1, 1, 2), (1, 2, 3))
