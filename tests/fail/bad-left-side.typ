// expect: left side of the model must be a symbol
#import "/src/zero-fit.typ": *
#regression.custom($y + 1 = a x$, (1, 2, 3), (1, 2, 3))
