// How statistics look in a document.
#import "/src/zero-fit.typ": *
#import "/tests/fixtures.typ"
#import "/src/lib/zero/src/zero.typ": zi
#set page(width: auto, height: auto, margin: .5em)

#let q = fixtures.stats_odd.x.map(zi.cm)
#let s = impl.statistics.summary(q)
#table(
  columns: 2,
  align: (left, right),
  [Mittelwert], s.average,
  [Median], s.median,
  [Modus], s.mode.join([, ]),
  [Minimum / Maximum], [#s.min / #s.max],
  [Varianz], s.variance,
  [Standardabweichung], s.std,
  [Standardfehler], s.standard-error,
  [25 % / 75 % / 95 %], [#s.percentile-25 / #s.percentile-75 / #s.percentile-95],
)

$overline(l) = #average(q)$, gewichtet: #weighted-average(q, errors: zi.mm(2)), $r = #impl.statistics.correlation(fixtures.stats_pair.x, fixtures.stats_pair.y)$
