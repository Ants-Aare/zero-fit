// The regressions of zero-fit with `float: true` as the default, see floats.typ.
#import "known.typ"
#let linear = {
  import "../regression.typ": linear
  linear.with(float: true)
}
#let quadratic = {
  import "../regression.typ": quadratic
  quadratic.with(float: true)
}
#let polynomial = {
  import "../regression.typ": polynomial
  polynomial.with(float: true)
}
#let exponential = {
  import "../regression.typ": exponential
  exponential.with(float: true)
}
#let logarithmic = {
  import "../regression.typ": logarithmic
  logarithmic.with(float: true)
}
#let power = {
  import "../regression.typ": power
  power.with(float: true)
}
#let custom = {
  import "../regression.typ": custom
  custom.with(float: true)
}
#let michaelis-menten = {
  import "../regression.typ": michaelis-menten
  michaelis-menten.with(float: true)
}
#let dose-response = {
  import "../regression.typ": dose-response
  dose-response.with(float: true)
}
#let logistic = {
  import "../regression.typ": logistic
  logistic.with(float: true)
}
#let gompertz = {
  import "../regression.typ": gompertz
  gompertz.with(float: true)
}
#let gaussian = {
  import "../regression.typ": gaussian
  gaussian.with(float: true)
}
