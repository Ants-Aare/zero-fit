// expect: parameters of the model are `a`, `b`
#import "/src/zero-fit.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#regression.custom($y = a x + b$, (1, 2, 3), (1, 2, 3), guess: (c: 1))
