// expect: either `x` or `y`, not both
#import "/src/zero-fit.typ": *
#import "@preview/zero:0.7.1": zi
#let r = regression.linear((1, 2, 3), (1, 2, 4))
#map(r, x: 1, y: 2)
