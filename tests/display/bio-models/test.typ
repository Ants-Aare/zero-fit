// The models for biology and chemistry in diagrams and tables.
#import "/src/zero-fit.typ": *
#import "@preview/lilaq:0.6.0" as lq
#set page(width: auto, height: auto, margin: .5em)

#let small = (width: 5cm, height: 3.5cm, legend: none)
#let mm = regression.michaelis-menten((0.5, 1, 2, 4, 8, 16), (2.0038, 3.4167, 4.9069, 6.799, 7.9585, 8.8424))
#let doses = (0.01, 0.03, 0.1, 0.3, 1, 3, 10, 30, 100)
#let dr = regression.dose-response(doses, (6.1149, 7.6454, 13.1705, 26.1452, 51.1269, 72.4553, 87.8392, 90.3032, 93.4185))
#let inhibition = regression.dose-response(doses, (94, 92, 86.8, 74, 50, 27, 13, 8, 6))
#let lo = regression.logistic(range(0, 22, step: 2), (0.0079, 0.0207, 0.0543, 0.1361, 0.3204, 0.5969, 0.8688, 1.0591, 1.0973, 1.1756, 1.2005))
#let go = regression.gompertz(range(0, 26, step: 2), (0.0019, 0.1187, 0.8975, 2.303, 3.8105, 4.6266, 5.2531, 5.8305, 5.5973, 6.0241, 6.0048, 5.946, 6.047))
#let ga = regression.gaussian(range(440, 562, step: 8), (0.0595, 0.0789, 0.1206, 0.2059, 0.346, 0.5247, 0.7176, 0.821, 0.852, 0.6914, 0.5235, 0.3436, 0.1996, 0.1257, 0.0735, 0.0586), offset: true)
#grid(
  columns: 3,
  gutter: 1em,
  lq.diagram(..small, ..display.plot(mm, band: "confidence")),
  lq.diagram(..small, xscale: "log", ..display.plot(dr), ..display.plot(inhibition)),
  lq.diagram(..small, ..display.plot(lo)),
  lq.diagram(..small, ..display.plot(go)),
  lq.diagram(..small, ..display.plot(ga, band: "prediction")),
  display.table(dr),
)
#display.equation(mm) \
#display.equation(lo) \
#display.equation(ga)
