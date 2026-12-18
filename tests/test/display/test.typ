// display.test inline and display.table for every kind of test, and a table in German.
#import "/src/zero-fit.typ" as zfit
#set page(width: 16cm, height: auto, margin: 5mm)

#let a = (0.412, 0.398, 0.425, 0.405, 0.418)
#let b = (0.436, 0.429, 0.452, 0.426, 0.441)
#let outliers = (10.1, 10.3, 9.9, 10.2, 10.0, 11.4)

#zfit.display.test(zfit.test.t(a, b)) \
#zfit.display.test(zfit.test.t(a, b, paired: true)) \
#zfit.display.test(zfit.test.t(a, mu: 0.4, alternative: "greater"), digits: 3, p-digits: 4) \
#zfit.display.test(zfit.test.f(a, b)) \
#zfit.display.test(zfit.test.anova(a, b, (0.41, 0.43, 0.42))) \
#zfit.display.test(zfit.test.grubbs(outliers)) \
#zfit.display.test(zfit.test.dixon(outliers))

#grid(
  columns: 3,
  gutter: 3mm,
  zfit.display.table(zfit.test.t(a, b)),
  zfit.display.table(zfit.test.t(a, mu: 0.4, alternative: "greater")),
  zfit.display.table(zfit.floats.test.t(a, b, paired: true)),
  zfit.display.table(zfit.test.f(a, b)),
  zfit.display.table(zfit.test.anova(a, b, (0.41, 0.43, 0.42))),
  zfit.display.table(zfit.test.grubbs(outliers)),
  {
    set text(lang: "de")
    zfit.display.table(zfit.test.dixon(outliers))
  },
)
