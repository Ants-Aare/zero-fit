// expect: the method "effective-variance" needs uncertainties in x
#import "/src/zero-fit.typ": *
#regression.linear((1, 2, 3), (1, 2, 4), yerr: 0.1, method: "effective-variance")
