#import "/src/zero-fit.typ"
#set page(width: auto, height: auto, margin: 1pt)

#let names(module) = dictionary(module).keys().sorted()
#assert.eq(
  names(zero-fit),
  (
    "average",
    "correlation",
    "covariance",
    "display",
    "help",
    "impl",
    "map",
    "median",
    "mode",
    "percentile",
    "regression",
    "standard-error",
    "std",
    "summary",
    "variance",
    "weighted-average",
  ),
)
#assert.eq(
  names(zero-fit.regression),
  ("custom", "exponential", "linear", "logarithmic", "polynomial", "power", "quadratic"),
)
#assert.eq(names(zero-fit.display), ("equation", "plot", "table"))
#assert.eq(names(zero-fit.impl), ("help", "models", "statistics", "utility"))
