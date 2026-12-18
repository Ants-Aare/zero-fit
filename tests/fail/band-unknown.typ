// expect: `band` takes "confidence", "prediction"
#import "/src/zero-fit.typ": *
#display.plot(regression.linear((1, 2, 3), (1, 2, 4)), band: "tolerance")
