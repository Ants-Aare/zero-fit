// Expressions in the format of the plugin (("add", ...), ("p", 0), ("x",), ...) as Typst math, e.g.
// the derivative of a model. Sums put negative terms after a minus, products with negative powers
// become fractions.

// precedence: 1 sum or signed, 2 product or fraction, 3 power, 4 atom
#let number(v) = {
  if calc.abs(v - calc.e) < 1e-12 { return $e$ }
  if calc.abs(v - calc.pi) < 1e-12 { return $pi$ }
  if calc.fract(v) == 0 and calc.abs(v) < 1e9 { return [#int(v)] }
  [#calc.round(v, digits: 4)]
}

#let is-number(node) = node.first() == "num"
#let wrap(rendered, level) = if rendered.at(1) < level { $(#rendered.at(0))$ } else { rendered.at(0) }

/// A term without its sign, and whether it was negative.
#let unsigned(node) = {
  if is-number(node) and node.at(1) < 0 { return (("num", -node.at(1)), true) }
  if node.first() == "neg" { return (node.at(1), true) }
  if node.first() == "mul" and is-number(node.at(1)) and node.at(1).at(1) < 0 {
    let c = -node.at(1).at(1)
    let rest = node.slice(2)
    return (if c == 1 { if rest.len() == 1 { rest.first() } else { ("mul", ..rest) } } else { ("mul", ("num", c), ..rest) }, true)
  }
  (node, false)
}

/// `node` as math: `x` the variable, `param(i)` parameter i. Returns (content, precedence).
#let render-node(node, x, param) = {
  let r(n) = render-node(n, x, param)
  let head = node.first()
  if head == "num" {
    let v = node.at(1)
    return if v < 0 { ($-#number(-v)$, 1) } else { (number(v), 4) }
  }
  if head == "x" { return (x, 4) }
  if head == "p" { return (param(int(node.at(1))), 4) }
  if head in ("add", "sub") {
    let parts = node.slice(1)
    let terms = if head == "sub" {
      (parts.first(),) + parts.slice(1).map(t => ("neg", t))
    } else { parts }
    // start with a positive term: c - x rather than -x + c
    let first = terms.position(t => not unsigned(t).at(1))
    if first != none and first > 0 { terms = (terms.at(first),) + terms.slice(0, first) + terms.slice(first + 1) }
    let out = ()
    for (i, term) in terms.enumerate() {
      let (magnitude, negative) = unsigned(term)
      let shown = wrap(r(magnitude), 2)
      out.push(if i == 0 { if negative { $-#shown$ } else { shown } } else if negative { $- #shown$ } else {
        $+ #shown$
      })
    }
    return (out.join(), 1)
  }
  if head == "neg" { return ($-#wrap(r(node.at(1)), 2)$, 1) }
  if head == "mul" or head == "div" {
    // numerator and denominator factors: powers with negative numeric exponents go below
    let factors = if head == "div" { (node.at(1), ("pow", node.at(2), ("num", -1.0))) } else { node.slice(1) }
    let (coefficient, factors) = if is-number(factors.first()) {
      (factors.first().at(1), factors.slice(1))
    } else { (1, factors) }
    let above = ()
    let below = ()
    for g in factors {
      if g.first() == "pow" and is-number(g.at(2)) and g.at(2).at(1) < 0 {
        let e = -g.at(2).at(1)
        below.push(if e == 1 { g.at(1) } else { ("pow", g.at(1), ("num", e)) })
      } else if g.first() == "div" {
        above.push(g.at(1))
        below.push(g.at(2))
      } else { above.push(g) }
    }
    let product(items, level) = items.map(g => wrap(r(g), level)).join($thin$)
    let magnitude = calc.abs(coefficient)
    // 1/n as a fraction: x/2 rather than 0.5 x
    let inverse = if magnitude != 0 { 1 / magnitude } else { 0 }
    if magnitude < 1 and calc.abs(inverse - calc.round(inverse)) < 1e-9 * inverse {
      below.insert(0, ("num", calc.round(inverse)))
      magnitude = 1
    }
    let top = if magnitude != 1 or above.len() == 0 {
      if above.len() == 0 { number(magnitude) } else { $#number(magnitude) #product(above, 2)$ }
    } else { product(above, 2) }
    let body = if below.len() == 0 { top } else {
      let bottom = if below.len() == 1 { r(below.first()).at(0) } else { product(below, 2) }
      $#top / #bottom$
    }
    return if coefficient < 0 { ($-#body$, 1) } else { (body, 2) }
  }
  if head == "pow" {
    let (b, e) = (node.at(1), node.at(2))
    if is-number(e) and e.at(1) == 0.5 { return ($sqrt(#r(b).at(0))$, 4) }
    if is-number(e) and e.at(1) < 0 { return r(("mul", ("pow", b, ("num", -e.at(1))), ("pow", ("num", 1.0), ("num", -1.0)))) }
    return ($#wrap(r(b), 4)^(#r(e).at(0))$, 3)
  }
  let a = r(node.at(1)).at(0)
  if head == "exp" { return ($e^(#a)$, 3) }
  if head == "sqrt" { return ($sqrt(#a)$, 4) }
  if head == "abs" { return ($lr(|#a|)$, 4) }
  let names = (
    ln: $ln$,
    sin: $sin$,
    cos: $cos$,
    tan: $tan$,
    asin: $arcsin$,
    acos: $arccos$,
    atan: $arctan$,
    sinh: $sinh$,
    cosh: $cosh$,
    tanh: $tanh$,
    sign: $op("sgn")$,
  )
  let name = names.at(head)
  ($#name (#a)$, 4)
}

/// The expression `node` as math, with `x` for the variable and `param(i)` for parameter i.
#let render(node, x, param) = render-node(node, x, param).at(0)
