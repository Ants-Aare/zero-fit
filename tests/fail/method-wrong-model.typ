// expect: unknown method "log-linear" for a power regression
#import "/src/zero-fit.typ": *
#regression.power((1, 2, 3), (1, 2, 4), method: "log-linear")
