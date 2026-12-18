// display.plot(band: ...): confidence and prediction bands, checked against the closed forms of a straight line.
#import "/src/zero-fit.typ": *
#import "/src/confidence.typ" as intervals
#import "/tests/util.typ": close
#import "@preview/lilaq:0.6.0" as lq
#set page(width: auto, height: auto, margin: .5em)

#let x = (1, 2, 3, 4, 5, 6, 7, 8)
#let y = (2.9, 5.3, 6.8, 9.1, 11.4, 12.7, 15.3, 16.8)
#let r = regression.linear(x, y)
#let (n, mean) = (x.len(), x.sum() / x.len())
#let sxx = x.map(v => calc.pow(v - mean, 2)).sum()
#let s = calc.sqrt(r.fit.residuals.map(e => e * e).sum() / (n - 2))
#let t = intervals.t-quantile(0.975, n - 2)
#let band-of(plots) = plots.find(p => "y2" in p)
#let check(kind, extra) = {
  let b = band-of(display.plot(r, band: kind))
  for (i, xi) in b.x.enumerate() {
    let fit = r.fit.values.a * xi + r.fit.values.b
    let half = t * s * calc.sqrt(extra + 1 / n + calc.pow(xi - mean, 2) / sxx)
    close(b.y2.at(i) - fit, half, rtol: 1e-6, what: kind)
    close(fit - b.y1.at(i), half, rtol: 1e-6, what: kind)
  }
}
#check("confidence", 0)
#check("prediction", 1)

// other levels and an explicit look
#let b = band-of(display.plot(r, band: (kind: "confidence", confidence: (k: 1))))
#let b95 = band-of(display.plot(r, band: "confidence"))
#close(b95.y2.first() - b95.y1.first(), t * (b.y2.first() - b.y1.first()), rtol: 1e-9)
#assert.eq(display.plot(r, band: ("confidence", "prediction")).filter(p => "y2" in p).len(), 2)

#let w = regression.exponential((0, 1, 2, 3, 4, 5), (5.1, 3.0, 1.9, 1.1, 0.68, 0.43), yerr: (0.3, 0.2, 0.15, 0.1, 0.08, 0.06))
#let small = (width: 5cm, height: 3.5cm, legend: none)
#grid(
  columns: 3,
  gutter: 1em,
  lq.diagram(..small, ..display.plot(r, band: "confidence")),
  lq.diagram(..small, ..display.plot(r, band: ("confidence", "prediction"))),
  lq.diagram(..small, ..display.plot(w, band: ("confidence", "prediction"), color: red)),
  lq.diagram(..small, ..display.plot(r), ..display.plot(regression.linear(x, y.map(v => v / 2)), band: "prediction")),
  lq.diagram(..small, ..display.plot(w, band: (kind: "prediction", confidence: 95%, fill: none, stroke: (dash: "dashed")))),
  lq.diagram(..small, ..display.plot(w, band: (kind: "confidence", fill: green.transparentize(60%)))),
)
