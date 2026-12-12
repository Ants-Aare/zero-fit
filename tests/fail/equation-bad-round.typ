// expect: `round` must be a dictionary
#import "/src/zero-fit.typ": *
#let r = regression.linear((1, 2, 3), (1, 2, 4))
#display.equation(r, round: 2)
