// expect: a prediction band needs the data of the fit
#import "/src/zero-fit.typ" as zfit
#import "@preview/lilaq:0.6.0" as lq
#lq.diagram(..zfit.display.plot(zfit.regression.known.linear(a: "1+-0.1", b: 2, domain: (0, 1)), band: "prediction"))
