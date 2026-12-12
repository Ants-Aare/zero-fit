// expect: some `y` uncertainties are zero
#import "/src/zero-fit.typ": *
#import "@preview/zero:0.7.1": zi
#regression.linear((1, 2, 3), (1, 2, 3), yerr: (0.1, 0, 0.1))
