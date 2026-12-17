// zero-fit with `float: true` as the default: the same API, but regressions, `map` and the
// statistics return plain floats. `#import "@preview/zero-fit:0.7.1": floats as zfit`.
// `float: false` still gives zero-calc quantities.
#import "floats/regression.typ"
#import "floats/test.typ"
#import "display.typ"
#import "help.typ": help
#import "impl.typ"
#let map = {
  import "map.typ": map
  map.with(float: true)
}
#let integrate = {
  import "integrate.typ": integrate
  integrate.with(float: true)
}
#let derive = {
  import "derive.typ": derive
  derive.with(float: true)
}
#let average = {
  import "statistics.typ": average
  average.with(float: true)
}
#let weighted-average = {
  import "statistics.typ": weighted-average
  weighted-average.with(float: true)
}
#let median = {
  import "statistics.typ": median
  median.with(float: true)
}
#let mode = {
  import "statistics.typ": mode
  mode.with(float: true)
}
#let variance = {
  import "statistics.typ": variance
  variance.with(float: true)
}
#let std = {
  import "statistics.typ": std
  std.with(float: true)
}
#let rsd = {
  import "statistics.typ": rsd
  rsd.with(float: true)
}
#let iqr = {
  import "statistics.typ": iqr
  iqr.with(float: true)
}
#let standard-error = {
  import "statistics.typ": standard-error
  standard-error.with(float: true)
}
#let percentile = {
  import "statistics.typ": percentile
  percentile.with(float: true)
}
#let covariance = {
  import "statistics.typ": covariance
  covariance.with(float: true)
}
#let correlation = {
  import "statistics.typ": correlation
  correlation.with(float: true)
}
#let summary = {
  import "statistics.typ": summary
  summary.with(float: true)
}
