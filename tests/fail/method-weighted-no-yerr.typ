// expect: the method "weighted" needs uncertainties in y
#import "/src/zero-fit.typ": *
#regression.linear((1, 2, 3), (1, 2, 4), method: "weighted")
