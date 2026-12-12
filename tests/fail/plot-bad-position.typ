// expect: the `position` of the info table must be an alignment
#import "/src/zero-fit.typ": *
#let r = regression.linear((1, 2, 3), (1, 2, 4))
#display.plot(r, info-table: (position: (1, 2)))
