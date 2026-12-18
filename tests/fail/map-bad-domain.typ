// expect: `domain` must be a pair
#import "/src/zero-fit.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#let r = regression.linear((1, 2, 3), (1, 2, 4))
#map(r, domain: 5)
