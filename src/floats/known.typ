// `zfit.regression.known` with `float: true` as the default, see floats.typ.
#let linear = {
  import "../known.typ": linear
  linear.with(float: true)
}
#let quadratic = {
  import "../known.typ": quadratic
  quadratic.with(float: true)
}
#let polynomial = {
  import "../known.typ": polynomial
  polynomial.with(float: true)
}
#let exponential = {
  import "../known.typ": exponential
  exponential.with(float: true)
}
#let logarithmic = {
  import "../known.typ": logarithmic
  logarithmic.with(float: true)
}
#let power = {
  import "../known.typ": power
  power.with(float: true)
}
#let michaelis-menten = {
  import "../known.typ": michaelis-menten
  michaelis-menten.with(float: true)
}
#let dose-response = {
  import "../known.typ": dose-response
  dose-response.with(float: true)
}
#let logistic = {
  import "../known.typ": logistic
  logistic.with(float: true)
}
#let gompertz = {
  import "../known.typ": gompertz
  gompertz.with(float: true)
}
#let gaussian = {
  import "../known.typ": gaussian
  gaussian.with(float: true)
}
#let custom = {
  import "../known.typ": custom
  custom.with(float: true)
}
