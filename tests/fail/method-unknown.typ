// expect: unknown method "cubic" for a linear regression, use auto, "ordinary", "weighted", "effective-variance"
#import "/src/zero-fit.typ": *
#regression.linear((1, 2, 3), (1, 2, 4), method: "cubic")
