// expect: `float` must be true or false
#import "/src/zero-fit.typ": *
#regression.linear((1, 2, 3), (1, 2, 4), float: "yes")
