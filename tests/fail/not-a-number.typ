// expect: cannot interpret
#import "/src/zero-fit.typ": *
#import "@preview/zero:0.7.1": zi
#regression.linear((1, 2, 3), (1, (a: 2), 3))
