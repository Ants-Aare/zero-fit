// expect: the `exclude` function must return true or false
#import "/src/zero-fit.typ": *
#regression.linear((1, 2, 3, 4), (1, 2, 3, 4), exclude: x => x)
