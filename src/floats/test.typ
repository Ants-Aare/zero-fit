// `zfit.test` with `float: true` as the default.
#let t = {
  import "../tests.typ": t
  t.with(float: true)
}
#let f = {
  import "../tests.typ": f
  f.with(float: true)
}
#let anova = {
  import "../tests.typ": anova
  anova.with(float: true)
}
#let grubbs = {
  import "../tests.typ": grubbs
  grubbs.with(float: true)
}
#let dixon = {
  import "../tests.typ": dixon
  dixon.with(float: true)
}
