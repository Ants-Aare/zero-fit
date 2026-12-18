// expect: `confidence` takes a level like 95%
#import "/src/zero-fit.typ": *
#display.table(regression.linear((1, 2, 3), (1, 2, 4)), confidence: (level: 95%, distribution: "cauchy"))
