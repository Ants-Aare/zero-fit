// Choosing the variable, parameter names and labels.
#import "/src/zero-fit.typ": *
#import "/tests/util.typ": *
#set page(width: auto, height: auto, margin: 1pt)

#let t = (0, 1, 2, 3, 4, 5)
#let c = t.map(t => 2 * calc.exp(-0.5 * t))

// the variable is the argument on the left side
#let r = regression.custom($c(t) = c_0 e^(-k t)$, t, c)
#assert.eq(r.fit.names, ("c-0", "k"))
#close(r.fit.values.c-0, 2, rtol: 1e-9)
#close(r.fit.values.k, 0.5, rtol: 1e-9)
#assert.eq(r.fit.x-label, $t$)
#assert.eq(r.fit.y-label, $c$)

// parameter order follows the first appearance in the model
#let r2 = regression.custom($y(t) = k + A t$, t, t.map(t => 1 + 2 * t))
#assert.eq(r2.fit.names, ("k", "A"))

// labels keep the original math for display
#assert.eq(r.fit.labels.at("c-0"), $c_0$)

// parameters are top-level fields unless they collide with result fields
#let r3 = regression.custom($y = "model" x + "method"$, t, t.map(t => 2 * t + 1))
#assert.eq(r3.model, "custom")
#assert.eq(r3.method, "ordinary least squares")
#close(r3.fit.values.model, 2, rtol: 1e-9)
#assert.eq(type(r3.parameters.model), content)

// a parameter named like the default variable name is fine if the variable
// is renamed
#let r4 = regression.custom($y(s) = x s$, t, t.map(t => 3 * t))
#close(r4.fit.values.x, 3, rtol: 1e-9)
