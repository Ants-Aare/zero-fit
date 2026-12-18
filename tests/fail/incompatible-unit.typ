// expect: cannot convert
#import "/src/zero-fit.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#regression.linear((1, 2, 3).map(zi.s), (1, 2, 3), x-unit: zi.m)
