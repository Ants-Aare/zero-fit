// expect: `units` has an entry for `V`
#import "/src/zero-fit.typ": *
#import "@preview/zero:0.7.1": zi
#regression.custom($y = a x + b$, (1, 2, 3), (1, 2, 3), units: (V: "m"))
