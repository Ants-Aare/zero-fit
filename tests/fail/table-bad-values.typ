// expect: `values` must be a dictionary of options
#import "/src/zero-fit.typ": *
#display.table(regression.linear((1, 2, 3), (1, 2, 4)), values: 3)
