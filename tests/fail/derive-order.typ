// expect: `order` must be a whole number of at least 1, got 0
#import "/src/zero-fit.typ": *
#derive(regression.linear((1, 2, 3), (1, 2, 4)), order: 0)
