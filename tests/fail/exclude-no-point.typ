// expect: there is no data point at x = 2.5
#import "/src/zero-fit.typ": *
#regression.linear((1, 2, 3, 4), (1, 2, 3, 4), exclude: 2.5)
