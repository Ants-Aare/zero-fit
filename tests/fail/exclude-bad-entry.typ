// expect: `exclude` takes x values, ranges like (from: 40, to: 60)
#import "/src/zero-fit.typ": *
#regression.linear((1, 2, 3, 4), (1, 2, 3, 4), exclude: (above: 3))
