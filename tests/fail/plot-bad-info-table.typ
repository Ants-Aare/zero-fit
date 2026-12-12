// expect: `info-table` must be none or a dictionary with `position` and `args`
#import "/src/zero-fit.typ": *
#let r = regression.linear((1, 2, 3), (1, 2, 4))
#display.plot(r, info-table: (place: top))
