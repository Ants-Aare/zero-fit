// expect: `fix` has an entry for `c`
#import "/src/zero-fit.typ": *
#regression.linear((1, 2, 3), (1, 2, 4), fix: (c: 0))
