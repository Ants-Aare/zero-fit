// expect: every parameter is fixed
#import "/src/zero-fit.typ": *
#regression.linear((1, 2, 3), (1, 2, 4), fix: (a: 1, b: 0))
