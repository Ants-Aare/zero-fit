// expect: `show-data` must be true or false
#import "/src/zero-fit.typ": *
#display.plot(regression.linear((1, 2, 3), (1, 2, 4)), show-data: "no")
