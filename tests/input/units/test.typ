// Unit handling: units for plain numbers, mixed units, conversion.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#import "/src/lib/zero/src/zero.typ": zi
#set page(width: auto, height: auto, margin: 1pt)

#let d = fixtures.linear

// units for plain numbers, all spellings
#for (xu, yu) in ((zi.s, zi.m), (zi.s(), zi.m()), ("s", "m"), (zi.declare("s"), zi.declare("m"))) {
  let r = regression.linear(d.x, d.y, x-unit: xu, y-unit: yu)
  matches(r, d.ref.ols)
  assert(same-unit(unit-of(r.a), unit-of(zi.declare("m s^-1")())))
  assert(same-unit(unit-of(r.b), unit-of(zi.m())))
}

// mixed units in one array are converted to the first one
#let mixed = d.x.enumerate().map(((i, v)) => if calc.even(i) { zi.s(v) } else { zi.ms(v * 1000) })
#matches(regression.linear(mixed, d.y), d.ref.ols)

// x-unit converts quantities: x in mm, fit in m
#let mm = d.x.map(v => zi.mm(v * 1000))
#let r = regression.linear(mm, d.y, x-unit: zi.m)
#matches(r, d.ref.ols)
#assert(same-unit(r.fit.x-unit, unit-of(zi.m())))

// without x-unit the fit happens in mm: slope is 1000 times smaller
#let r-mm = regression.linear(mm, d.y)
#close(r-mm.fit.values.a * 1000, d.ref.ols.values.at(0))

// uncertainties are converted with the values
#let ymm = range(d.x.len()).map(i => zi.mm(str(d.y.at(i) * 1000) + "+-" + str(d.yerr.at(i) * 1000)))
#matches(regression.linear(d.x, ymm, y-unit: zi.m), d.ref.wls)

// litres and SI: liter(3e-3) style values
#let v = d.y.map(y => zi.liter(y * 1e-3))
#let r-l = regression.linear(d.x, v, y-unit: zi.declare("m^3"))
#close(r-l.fit.values.a, d.ref.ols.values.at(0) * 1e-6, rtol: 1e-6)

// parameter units of every model (x in s, y in m)
#let s = unit-of(zi.s())
#let m = unit-of(zi.m())
#let u(r, name) = unit-of(r.parameters.at(name))
#let q = regression.quadratic(fixtures.quadratic.x, fixtures.quadratic.y, x-unit: zi.s, y-unit: zi.m)
#assert(same-unit(u(q, "a"), unit-of(zi.declare("m s^-2")())))
#assert(same-unit(u(q, "b"), unit-of(zi.declare("m s^-1")())))
#assert(same-unit(u(q, "c"), m))
#let e = regression.exponential(fixtures.exponential.x, fixtures.exponential.y, x-unit: zi.s, y-unit: zi.m)
#assert(same-unit(u(e, "a"), m))
#assert(same-unit(u(e, "b"), unit-of(zi.declare("s^-1")())))
#let l = regression.logarithmic(fixtures.logarithmic.x, fixtures.logarithmic.y, y-unit: zi.m)
#assert(same-unit(u(l, "a"), m))
#assert(same-unit(u(l, "b"), m))
#let p = regression.power((1, 2, 3, 4), (1, 4, 9, 16), x-unit: zi.s, y-unit: zi.m)
#assert(same-unit(u(p, "a"), unit-of(zi.declare("m s^-2")())))
#assert.eq(u(p, "b"), none)
