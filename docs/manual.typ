// The zero-fit manual: `typst compile --root . docs/manual.typ` (or `make manual`).
#import "@preview/tidy:0.4.3"
#import "/src/lib/zero/src/zero.typ": num, zi
#import "/src/lib/zero-calc/src/zero-calc.typ" as zcalc
#import "@preview/lilaq:0.6.0" as lq
#import "/src/zero-fit.typ" as zfit

#let package = toml("/typst.toml").package
#set document(title: "zero-fit manual", author: package.authors.map(a => a.split("<").first().trim()))
#set page(numbering: "1", margin: (x: 2cm, y: 2.5cm))
#set text(size: 10.5pt)
#set heading(numbering: none)
#show link: underline

#align(center)[
  #text(2.4em, weight: "bold")[zero-fit]
  #v(-.5em)
  #text(1.2em)[Version #package.version]
  #v(.3em)
  #eval(package.description, mode: "markup") \
  #link(package.repository)
]

#v(1em)
#outline(depth: 2, indent: auto)
#pagebreak()

= Usage
```typ
#import "/src/lib/zero/src/zero.typ": zi
#import "@preview/zero-calc:0.7.1" as zcalc
#import "@preview/zero-fit:0.7.2" as zfit
#import "@preview/lilaq:0.6.0" as lq

#let reg = zfit.regression.linear(
  (1, 2, 3, 4).map(zi.s),
  ("2.1+-0.2", "3.9+-0.2", "6.2+-0.3", "7.8+-0.3"),
)
#zfit.display.equation(reg)
#lq.diagram(..zfit.display.plot(reg))
#zcalc.mul(reg.a, zi.s(10))
```
#let reg = zfit.regression.linear((1, 2, 3, 4).map(zi.s), ("2.1+-0.2", "3.9+-0.2", "6.2+-0.3", "7.8+-0.3"))
#zfit.display.equation(reg)

#lq.diagram(..zfit.display.plot(reg), width: 100%)

#zcalc.mul(reg.a, zi.s(10))

Import zero-fit as `zfit`. The regressions are in
`zfit.regression`.
You can display your regressions using `zfit.display` and perform calculations and plotting using `zfit.map`.

There are also many general purpose statistics methods such as `zfit.average`, `zfit.std`, etc., and
statistical tests in `zfit.test`: t-tests, the F-test, a one-way ANOVA and the outlier tests of Grubbs and Dixon.

Regressions, `zfit.map` and the statistics return zero-calc quantities, or plain floats with
`float: true`. #raw("#import \"@preview/zero-fit:0.7.2\": floats as zfit", lang: "typ") gives the
same API with `float: true` as the default.

Everything in this manual can also be printed into your own document with
#raw("#zfit.help()", lang: "typ"), e.g. #raw("#zfit.help(\"regression.linear\")", lang: "typ").

// the examples see zero-fit as `zfit` and zero-calc as `zcalc`, like users import them.
// `zfit` without `impl`: it holds the wasm plugin, which tidy would hash for every example
#import "/src/zero-fit.typ" as zfit
#let scope = (zfit: zfit, zcalc: zcalc, lq: lq, zi: zi, num: num)
#let section(title, namespace, files, names) = {
  pagebreak(weak: true)
  heading(level: 1, title)
  let module = tidy.parse-module(
    files.map(f => read("/src/" + f)).join("\n"),
    name: namespace,
    scope: scope,
    label-prefix: namespace + ".",
  )
  // the files also hold internal functions: only show what is exported
  module.functions = module.functions.filter(f => f.name in names)
  module.variables = ()
  tidy.show-module(
    module,
    style: tidy.styles.default,
    show-module-name: false,
    show-outline: false,
    first-heading-level: 1,
    sort-functions: false,
  )
}

#section([Regressions: `zfit.regression`], "zfit.regression", ("regression.typ",), dictionary(zfit.regression).keys())
#section(
  [Known parameters: `zfit.regression.known`],
  "zfit.regression.known",
  ("known.typ",),
  dictionary(zfit.regression.known).keys(),
)
#section([Statistical tests: `zfit.test`], "zfit.test", ("tests.typ",), dictionary(zfit.test).keys())
#section([Display: `zfit.display`], "zfit.display", ("display.typ",), dictionary(zfit.display).keys())
#section(
  [Evaluation, statistics and help: `zfit`],
  "zfit",
  ("map.typ", "derive.typ", "integrate.typ", "statistics.typ", "help.typ"),
  dictionary(zfit).keys(),
)
