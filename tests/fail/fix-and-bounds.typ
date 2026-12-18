// expect: `b` is fixed, it can't have bounds too
#import "/src/zero-fit.typ": *
#regression.linear((1, 2, 3), (1, 2, 4), fix: (b: 0), bounds: (b: (0, 1)))
