// expect: only contain one `=`
#import "/src/zero-fit.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#regression.custom($y = a x = b$, (1, 2, 3, 4), (1, 2, 3, 4))
