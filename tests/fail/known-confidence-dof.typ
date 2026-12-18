// expect: a confidence interval with Student's t needs the degrees of freedom: give `dof` to zfit.regression.known
#import "/src/zero-fit.typ" as zfit
#import "@preview/lilaq:0.6.0" as lq
#zfit.display.equation(zfit.regression.known.linear(a: "1+-0.1", b: 2), confidence: 95%)
