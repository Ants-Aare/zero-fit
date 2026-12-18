// expect: `fix` and `bounds` work with the methods
#import "/src/zero-fit.typ": *
#regression.exponential((1, 2, 3), (1, 2, 4), fix: (a: 1), method: "log-linear")
