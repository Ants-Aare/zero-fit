// The text of display.table follows `text.lang`, English for unknown languages.
#import "/src/zero-fit.typ": *
#import "/src/locale.typ"
#import "/src/lib/zero/src/zero.typ": zi
#set page(width: auto, height: auto, margin: .5em)

#let reg = regression.exponential((0, 1, 2, 3, 4), (5.1, 3.0, 1.9, 1.1, 0.68), yerr: 0.1)
#let lin = regression.exponential((0, 1, 2, 3, 4), (5.1, 3.0, 1.9, 1.1, 0.68), method: "log-linear")
#let s = summary((12.1, 12.4, 11.9, 12.2, 12.4).map(zi.cm))
#let _ = s.remove("mode")
#grid(
  columns: 3,
  gutter: 1em,
  { set text(lang: "de"); display.table(reg, omit-dof: false) },
  { set text(lang: "fr"); display.table(lin, omit-dof: false) },
  { set text(lang: "es"); display.table(s) },
  { set text(lang: "xx"); display.table(lin) },
)

// every language has every term, and the methods are translated
#for (lang, terms) in locale.terms {
  assert.eq(terms.keys(), locale.terms.en.keys(), message: lang)
}
#{
  set text(lang: "de")
  context assert.eq(locale.method("weighted least squares"), "gewichtete kleinste Quadrate")
  context assert.eq(locale.method("log-log (ordinary least squares)"), "log-log (gewöhnliche kleinste Quadrate)")
  context assert.eq(locale.method("something else"), "something else")
}
#{
  set text(lang: "ja")
  context assert.eq(locale.term("std"), "標準偏差")
}
