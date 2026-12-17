// The files documenting each namespace of zero-fit, as users see it after
// `#import "@preview/zero-fit:0.7.1" as zfit`. "" is the top level, `zfit`.
#let namespaces = (
  "": ("map.typ", "derive.typ", "integrate.typ", "statistics.typ", "help.typ"),
  "regression": ("regression.typ",),
  "regression.known": ("known.typ",),
  "display": ("display.typ",),
  "test": ("tests.typ",),
)

#let help-box(body) = block(
  width: 100%,
  inset: 1em,
  stroke: luma(170),
  fill: luma(250),
  radius: 3pt,
  breakable: true,
  {
    text(1.4em, weight: "bold")[zero-fit #h(1fr) help]
    body
  },
)

/// Prints the documentation of zero-fit into your document.
///
/// Call it without arguments for the whole documentation, with a name for one
/// function, namespace or parameter. Delete the call when you are done.
///
/// ```typ
/// #zfit.help()                            // everything
/// #zfit.help("regression.linear")         // one function
/// #zfit.help("regression")                // a whole namespace
/// #zfit.help("average")                   // a top-level function
/// #zfit.help("display.plot(info-table)")  // one parameter
/// ```
/// -> content
#let help(
  /// What to show: `"regression.linear"`, `"average"`, a namespace like `"display"`,
  /// or a parameter like `"regression.linear(method)"`. Nothing shows everything.
  /// -> str
  ..args,
) = {
  import "@preview/tidy:0.4.3"
  import "@preview/lilaq:0.6.0" as lq
  import "lib/zero/src/zero.typ": num, zi
  // import "@preview/zero-calc:0.7.1" as zcalc
  import "lib/zero-calc/src/zero-calc.typ" as zcalc
  import "zero-fit.typ" as zfit

  let id = repr(args.pos())
  {
    let scope = (zfit: zfit, zcalc: zcalc, lq: lq, zi: zi, num: num)
    let exported(namespace) = if namespace == "" { dictionary(zfit).keys() } else {
      dictionary(namespace.split(".").fold(zfit, (module, key) => dictionary(module).at(key))).keys()
    }
    let parse(namespace) = {
      let module = tidy.parse-module(
        namespaces.at(namespace).map(read).join("\n"),
        name: if namespace == "" { "zfit" } else { "zfit." + namespace },
        scope: scope,
        label-prefix: "zfit-help-" + id + "-" + namespace + "-",
      )
      module.functions = module.functions.filter(f => f.name in exported(namespace))
      module.variables = ()
      module
    }
    let render(module) = [
      #heading(module.name, depth: 2)
      #label(module.label-prefix)
      #tidy.show-module(
        module,
        first-heading-level: 2,
        sort-functions: false,
        show-module-name: false,
      )]

    if args.named().len() > 0 {
      panic("zero-fit: help has no parameter " + repr(args.named().keys().first()))
    }
    let names = args.pos()

    if names.len() == 0 {
      return help-box(
        (
          [Modules:],
          list(..namespaces
            .keys()
            .map(x => link(label("zfit-help-" + id + "-" + x + "-"), if x == "" { "zfit" } else { "zfit." + x }))),
          v(2em),
          ..namespaces.keys().map(namespace => render(parse(namespace))),
        ).join(),
      )
    }

    let name = names.first()
    assert.eq(
      type(name),
      str,
      message: "zero-fit: help expects a name like \"regression.linear\" or \"average\", got " + repr(name),
    )
    let name = name.trim().trim("zero-fit.", at: start).trim("zfit.", at: start)
    if name in namespaces and name != "" {
      return help-box(render(parse(name)))
    }

    let parameter = none
    let match = name.match(regex("^(.*)\((.*)\)$"))
    if match != none {
      name = match.captures.first()
      parameter = match.captures.last().trim()
      if parameter == "" { parameter = none }
    }
    let parts = name.split(".")
    let definition = parts.pop()
    let namespace = parts.join(".", default: "")
    assert(namespace in namespaces, message: "zero-fit: help knows no namespace `" + namespace + "`")

    let module = parse(namespace)
    let function = module.functions.find(f => f.name == definition)
    let path = if namespace == "" { definition } else { namespace + "." + definition }
    assert(function != none, message: "zero-fit: there is no documented function `" + path + "`")

    if parameter != none {
      let key = if parameter in function.args { parameter } else { ".." + parameter }
      assert(key in function.args, message: "zero-fit: `" + path + "` has no parameter `" + parameter + "`")
      function.args = ((key): function.args.at(key))
    }
    module.functions = (function,)

    help-box(render(module))
  }
}
