// expect: cannot convert
#import "/src/zero-fit.typ": *
#import "@preview/zero:0.7.1": zi
#regression.linear((1, 2, 3).map(zi.s), (1, 2, 3), x-unit: zi.m)
