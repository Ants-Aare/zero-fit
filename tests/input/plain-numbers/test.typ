// Arrays of ints and floats.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#set page(width: auto, height: auto, margin: 1pt)

#let d = fixtures.linear
#let floats = regression.linear(d.x, d.y)
#let ints = regression.linear(d.x.map(int), d.y)
#matches(ints, d.ref.ols)
#assert.eq(floats.fit.values, ints.fit.values)

// integer data on both axes
#let r = regression.linear((0, 1, 2, 3), (1, 3, 5, 7))
#close(r.fit.values.a, 2)
#close(r.fit.values.b, 1)

// without units the parameters have none
#assert.eq(unit-of(r.a), none)
#assert.eq(r.fit.x-unit, none)
