// expect: `units` has an entry for `V`
#import "/src/zero-fit.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#regression.custom($y = a x + b$, (1, 2, 3), (1, 2, 3), units: (V: "m"))
