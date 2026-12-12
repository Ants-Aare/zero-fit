// expect: only contain one `=`
#import "/src/zero-fit.typ": *
#import "@preview/zero:0.7.1": zi
#regression.custom($y = a x = b$, (1, 2, 3, 4), (1, 2, 3, 4))
