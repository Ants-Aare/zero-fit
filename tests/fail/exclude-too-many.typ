// expect: needs at least 3 data points
#import "/src/zero-fit.typ": *
#regression.linear((1, 2, 3, 4), (1, 2, 3, 4), exclude: (from: 3))
