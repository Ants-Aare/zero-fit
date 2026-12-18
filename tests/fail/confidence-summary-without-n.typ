// expect: a confidence interval for a summary needs its `n`
#import "/src/zero-fit.typ": *
#let s = summary((1, 2, 3))
#let _ = s.remove("n")
#display.table(s, confidence: 95%)
