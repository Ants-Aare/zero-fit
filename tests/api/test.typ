#import "/src/zero-fit.typ"
#set page(width: auto, height: auto, margin: 1pt)

#let names(module) = dictionary(module).keys().sorted()
#assert.eq(
  names(zero-fit),
  (
    "average",
    "correlation",
    "covariance",
    "derive",
    "display",
    "floats",
    "help",
    "impl",
    "integrate",
    "iqr",
    "map",
    "median",
    "mode",
    "percentile",
    "regression",
    "rsd",
    "standard-error",
    "std",
    "summary",
    "test",
    "variance",
    "weighted-average",
  ),
)
#assert.eq(
  names(zero-fit.regression),
  ("custom", "dose-response", "exponential", "gaussian", "gompertz", "known", "linear", "logarithmic", "logistic", "michaelis-menten", "polynomial", "power", "quadratic"),
)
#assert.eq(names(zero-fit.display), ("equation", "plot", "table", "test"))
#assert.eq(
  names(zero-fit.regression.known),
  names(zero-fit.regression).filter(n => n != "known"),
)
#assert.eq(names(zero-fit.test), ("anova", "dixon", "f", "grubbs", "t"))
#assert.eq(names(zero-fit.impl), ("help", "models", "statistics", "utility"))

// `floats` mirrors the whole API
#assert.eq(names(zero-fit.floats), names(zero-fit).filter(n => n != "floats"))
#assert.eq(names(zero-fit.floats.regression), names(zero-fit.regression))
#assert.eq(names(zero-fit.floats.regression.known), names(zero-fit.regression.known))
#assert.eq(names(zero-fit.floats.test), names(zero-fit.test))


#zero-fit.regression.