// expect: a regression without data needs a `domain` to plot
#import "/src/zero-fit.typ" as zfit
#import "@preview/lilaq:0.6.0" as lq
#lq.diagram(..zfit.display.plot(zfit.regression.known.linear(a: 1, b: 2)))
