// Typst math syntax understood in custom models. Every model is fitted to
// exact data generated from the same function, so the fit must be perfect.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#set page(width: auto, height: auto, margin: 1pt)

#let xs = (0.5, 0.8, 1.2, 1.7, 2.3, 3.1, 4.0, 5.2, 6.5, 8.0)
// `symmetric`: the model has a sign symmetry, compare magnitudes only
#let check(model, f, expected, guess: (:), symmetric: false) = {
  let r = regression.custom(model, xs, xs.map(f), guess: guess)
  for (name, value) in expected {
    let got = r.fit.values.at(name)
    if symmetric { got = calc.abs(got) }
    close(got, value, rtol: 1e-6, atol: 1e-9, what: repr(model) + " " + name)
  }
  close(r.fit.r-squared, 1, atol: 1e-10, what: repr(model) + " R²")
  // the Typst evaluator (map, residuals) agrees with the fitted wasm model
  let scale = calc.max(..xs.map(f).map(calc.abs))
  for residual in r.fit.residuals { close(residual, 0, atol: 1e-9 * scale, what: repr(model) + " residual") }
  let (_, ys) = map(r, x: xs, float: true)
  for (y, x) in ys.zip(xs) { close(y, f(x), rtol: 1e-8, atol: 1e-9, what: repr(model) + " map") }
}

// arithmetic: +, -, implicit and explicit products, fractions, slash
#check($y = a x - b$, x => 2 * x - 3, (a: 2, b: 3))
#check($y = a dot x + b times 2$, x => 2 * x + 6, (a: 2, b: 3))
#check($y = -a x + b$, x => -2 * x + 1, (a: 2, b: 1))
#check($y = a/x + b$, x => 3 / x + 1, (a: 3, b: 1))
#check($y = (a + x)/(b + x)$, x => (1 + x) / (4 + x), (a: 1, b: 4))
// implicit multiplication with parentheses
#check($y = a(x + b)$, x => 2 * (x + 1.5), (a: 2, b: 1.5))
#check($y = a (x - b)^2$, x => 0.5 * calc.pow(x - 3, 2), (a: 0.5, b: 3), guess: (b: 2))
// powers, roots
#check($y = a x^2.5$, x => 1.5 * calc.pow(x, 2.5), (a: 1.5))
#check($y = a x^(b + 1)$, x => 2 * calc.pow(x, 1.5), (a: 2, b: 0.5))
#check($y = a sqrt(x) + b$, x => 2 * calc.sqrt(x) + 1, (a: 2, b: 1))
#check($y = a root(3, x)$, x => 2 * calc.pow(x, 1 / 3), (a: 2))
// exponentials and logarithms
#check($y = a e^(b x)$, x => 2 * calc.exp(-0.3 * x), (a: 2, b: -0.3))
#check($y = a exp(b x)$, x => 2 * calc.exp(-0.3 * x), (a: 2, b: -0.3))
#check($y = a ln(x) + b$, x => 2 * calc.ln(x) + 1, (a: 2, b: 1))
#check($y = a log(x) + b$, x => 2 * calc.log(x) + 1, (a: 2, b: 1))
#check($y = a log_2(x)$, x => 2 * calc.log(x, base: 2), (a: 2))
#check($y = a 10^(b x)$, x => 2 * calc.pow(10, 0.1 * x), (a: 2, b: 0.1))
// trigonometric and hyperbolic functions
#check($y = a sin(x) + b cos(x)$, x => 2 * calc.sin(x) + 0.5 * calc.cos(x), (a: 2, b: 0.5))
// a tanh(b x) = (-a) tanh(-b x)
#check($y = a tanh(b x)$, x => 3 * calc.tanh(0.4 * x), (a: 3, b: 0.4), symmetric: true)
#check($y = a arctan(b x)$, x => 1.5 * calc.atan(0.7 * x).rad(), (a: 1.5, b: 0.7), symmetric: true)
#check(
  $y = a arcsin(x/10) + b arccos(x/10)$,
  x => 2 * calc.asin(x / 10).rad() + 0.5 * calc.acos(x / 10).rad(),
  (a: 2, b: 0.5),
)
#check($y = a sinh(x/4) + b cosh(x/4)$, x => 2 * calc.sinh(x / 4) + 0.5 * calc.cosh(x / 4), (a: 2, b: 0.5))
#check($y = a tan(x/10)$, x => 3 * calc.tan(x / 10), (a: 3))
// absolute value, constants pi and e
#check($y = a abs(x - 3)$, x => 2 * calc.abs(x - 3), (a: 2))
#check($y = a |x - 3|$, x => 2 * calc.abs(x - 3), (a: 2))
#check($y = a pi x + e$, x => 2 * calc.pi * x + calc.e, (a: 2))
#check($y = a x + 2.5$, x => 2 * x + 2.5, (a: 2))
// greek and subscripted parameter names
#check($y = alpha x + beta_0$, x => 2 * x + 1, (alpha: 2, beta-0: 1))
// a model without a left side
#check($a x + b$, x => 2 * x + 1, (a: 2, b: 1))
