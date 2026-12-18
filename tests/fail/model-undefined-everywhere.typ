// expect: could not evaluate the model
#import "/src/zero-fit.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#regression.custom($y = a ln(-x)$, (1, 2, 3), (1, 2, 3))
