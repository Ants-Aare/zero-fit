// expect: `guess` has an entry for `c`, but the parameters of the model are `a`, `b`
#import "/src/zero-fit.typ": *
#regression.exponential((1, 2, 3), (1, 2, 4), guess: (c: 1))
