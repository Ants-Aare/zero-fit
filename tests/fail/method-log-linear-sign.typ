// expect: the log-linear method needs all y values to be positive
#import "/src/zero-fit.typ": *
#regression.exponential((1, 2, 3, 4), (1, -2, 4, 8), method: "log-linear")
