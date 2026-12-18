// expect: `float` must be true or false
#import "/src/zero-fit.typ": *
#map(regression.linear((1, 2, 3), (1, 2, 4)), x: 1, float: 1)
