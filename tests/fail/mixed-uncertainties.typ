// expect: some `y` values have an uncertainty and others
#import "/src/zero-fit.typ": *
#import "@preview/zero:0.7.1": zi
#regression.linear((1, 2, 3), ("1+-0.1", "2", "3+-0.1"))
