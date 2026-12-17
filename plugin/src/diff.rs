//! Symbolic derivatives of model expressions with respect to x, simplified for display.
//!
//! Expressions are brought into a canonical form with only sums, products, powers and functions
//! (a − b is a + (−1)·b, a / b is a · b^(−1)), in which like terms and like factors are collected.
//! Sums of fractions are put over a common denominator when that makes them shorter, e.g.
//! V/(K + S) − V S/(K + S)² becomes V K/(K + S)².

use crate::expr::as_f64;
use ciborium::Value;
use std::cmp::Ordering;

#[derive(Clone, Debug, PartialEq)]
pub enum E {
    Num(f64),
    X,
    P(usize),
    Add(Vec<E>),
    Mul(Vec<E>),
    Pow(Box<E>, Box<E>),
    F(&'static str, Box<E>),
}

use E::*;

const FUNCTIONS: [&str; 14] =
    ["exp", "ln", "sqrt", "abs", "sin", "cos", "tan", "asin", "acos", "atan", "sinh", "cosh", "tanh", "sign"];

fn num(v: f64) -> E {
    Num(v)
}
fn pow(b: E, e: E) -> E {
    Pow(Box::new(b), Box::new(e))
}
fn f(name: &'static str, a: E) -> E {
    F(name, Box::new(a))
}
fn neg(a: E) -> E {
    Mul(vec![num(-1.0), a])
}

/// Reads an expression in the plugin's format: ("add", ...), ("p", 0), ("x",), ("num", 2.0), ...
pub fn read(value: &Value) -> Result<E, String> {
    let items = match value {
        Value::Array(items) if !items.is_empty() => items,
        other => return Err(format!("malformed expression node: {other:?}")),
    };
    let head = match &items[0] {
        Value::Text(t) => t.as_str(),
        other => return Err(format!("malformed expression head: {other:?}")),
    };
    let args = items[1..].iter().map(read);
    let arg = |i: usize| read(items.get(i + 1).ok_or_else(|| format!("\"{head}\" needs more operands"))?);
    Ok(match head {
        "num" => Num(items.get(1).and_then(as_f64).ok_or("constant node without a number")?),
        "x" => X,
        "p" => P(items.get(1).and_then(as_f64).ok_or("parameter node without an index")? as usize),
        "add" => Add(args.collect::<Result<_, _>>()?),
        "mul" => Mul(args.collect::<Result<_, _>>()?),
        "sub" => {
            let mut terms: Vec<E> = args.collect::<Result<_, _>>()?;
            if terms.len() == 1 {
                neg(terms.remove(0))
            } else {
                let first = terms.remove(0);
                Add(std::iter::once(first).chain(terms.into_iter().map(neg)).collect())
            }
        }
        "neg" => neg(arg(0)?),
        "div" => Mul(vec![arg(0)?, pow(arg(1)?, num(-1.0))]),
        "pow" => pow(arg(0)?, arg(1)?),
        name => {
            let name = FUNCTIONS.iter().find(|n| **n == name).ok_or_else(|| format!("unknown operation \"{name}\""))?;
            f(name, arg(0)?)
        }
    })
}

/// Writes an expression in the plugin's format.
pub fn write(e: &E) -> Value {
    let t = |s: &str| Value::Text(s.into());
    let node = |head: &str, children: Vec<Value>| Value::Array(std::iter::once(t(head)).chain(children).collect());
    match e {
        Num(v) => node("num", vec![Value::Float(*v)]),
        X => node("x", vec![]),
        P(i) => node("p", vec![Value::Integer((*i as u64).into())]),
        Add(a) => node("add", a.iter().map(write).collect()),
        Mul(a) => node("mul", a.iter().map(write).collect()),
        Pow(b, x) => node("pow", vec![write(b), write(x)]),
        F(name, a) => node(name, vec![write(a)]),
    }
}

/// d/dx of `e`, not simplified.
fn derivative(e: &E) -> E {
    match e {
        Num(_) | P(_) => num(0.0),
        X => num(1.0),
        Add(a) => Add(a.iter().map(derivative).collect()),
        Mul(a) => Add(
            (0..a.len())
                .map(|i| Mul(a.iter().enumerate().map(|(j, g)| if i == j { derivative(g) } else { g.clone() }).collect()))
                .collect(),
        ),
        Pow(b, x) => {
            if !depends(x) {
                // b^c: c b^(c-1) b'
                Mul(vec![(**x).clone(), pow((**b).clone(), Add(vec![(**x).clone(), num(-1.0)])), derivative(b)])
            } else {
                // b^g = e^(g ln b): b^g (g' ln b + g b'/b)
                Mul(vec![
                    e.clone(),
                    Add(vec![
                        Mul(vec![derivative(x), f("ln", (**b).clone())]),
                        Mul(vec![(**x).clone(), derivative(b), pow((**b).clone(), num(-1.0))]),
                    ]),
                ])
            }
        }
        F(name, a) => {
            let a0 = (**a).clone();
            let outer = match *name {
                "exp" => e.clone(),
                "ln" => pow(a0, num(-1.0)),
                "sqrt" => Mul(vec![num(0.5), pow(a0, num(-0.5))]),
                "abs" => f("sign", a0),
                "sin" => f("cos", a0),
                "cos" => neg(f("sin", a0)),
                "tan" => pow(f("cos", a0), num(-2.0)),
                "asin" => pow(Add(vec![num(1.0), neg(pow(a0, num(2.0)))]), num(-0.5)),
                "acos" => neg(pow(Add(vec![num(1.0), neg(pow(a0, num(2.0)))]), num(-0.5))),
                "atan" => pow(Add(vec![num(1.0), pow(a0, num(2.0))]), num(-1.0)),
                "sinh" => f("cosh", a0),
                "cosh" => f("sinh", a0),
                "tanh" => pow(f("cosh", a0), num(-2.0)),
                _ => num(0.0), // sign: 0 almost everywhere
            };
            Mul(vec![outer, derivative(a)])
        }
    }
}

fn depends(e: &E) -> bool {
    match e {
        X => true,
        Num(_) | P(_) => false,
        Add(a) | Mul(a) => a.iter().any(depends),
        Pow(b, x) => depends(b) || depends(x),
        F(_, a) => depends(a),
    }
}

/// A total order for sorting terms and factors: numbers, parameters, x, then the rest.
fn rank(e: &E) -> u8 {
    match e {
        Num(_) => 0,
        P(_) => 1,
        X => 2,
        Pow(..) => 3,
        F(..) => 4,
        Mul(_) => 5,
        Add(_) => 6,
    }
}
fn compare(a: &E, b: &E) -> Ordering {
    rank(a).cmp(&rank(b)).then_with(|| match (a, b) {
        (Num(x), Num(y)) => x.total_cmp(y),
        (P(i), P(j)) => i.cmp(j),
        (Pow(b1, x1), Pow(b2, x2)) => compare(b1, b2).then_with(|| compare(x1, x2)),
        (F(n1, a1), F(n2, a2)) => n1.cmp(n2).then_with(|| compare(a1, a2)),
        (Add(u), Add(v)) | (Mul(u), Mul(v)) => {
            u.iter().zip(v).map(|(p, q)| compare(p, q)).find(|o| o.is_ne()).unwrap_or(u.len().cmp(&v.len()))
        }
        _ => Ordering::Equal,
    })
}

fn order(a: &E, b: &E) -> Ordering {
    // the base of a power sorts like the base, so x and x² stay together
    fn key(e: &E) -> &E {
        match e {
            Pow(b, _) => b,
            e => e,
        }
    }
    let (ka, kb) = (key(a), key(b));
    rank(ka).cmp(&rank(kb)).then_with(|| compare(ka, kb)).then_with(|| compare(a, b))
}

fn is_int(v: f64) -> bool {
    v.fract() == 0.0 && v.abs() < 1e9
}

/// The numeric coefficient and the rest of a term.
fn split(term: E) -> (f64, E) {
    match term {
        Num(v) => (v, num(1.0)),
        Mul(mut a) if matches!(a.first(), Some(Num(_))) => {
            let c = if let Num(v) = a.remove(0) { v } else { unreachable!() };
            (c, if a.len() == 1 { a.remove(0) } else { Mul(a) })
        }
        other => (1.0, other),
    }
}

/// Base and exponent of a factor.
fn base_exp(factor: E) -> (E, E) {
    match factor {
        Pow(b, x) => (*b, *x),
        other => (other, num(1.0)),
    }
}

pub fn simplify(e: E) -> E {
    match e {
        Add(a) => normalize(Add(a.into_iter().map(simplify).collect())),
        Mul(a) => normalize(Mul(a.into_iter().map(simplify).collect())),
        Pow(b, x) => normalize(pow(simplify(*b), simplify(*x))),
        F(name, a) => normalize(f(name, simplify(*a))),
        other => normalize(other),
    }
}

/// Like `simplify`, for an expression whose children are already simplified.
fn normalize(e: E) -> E {
    match e {
        Num(v) => Num(if v == 0.0 { 0.0 } else { v }),
        X | P(_) => e,
        F(name, a) => {
            let a = *a;
            match (name, &a) {
                (_, Num(v)) => {
                    let value = match name {
                        "exp" => v.exp(),
                        "ln" => v.ln(),
                        "sqrt" => v.sqrt(),
                        "abs" => v.abs(),
                        "sin" => v.sin(),
                        "cos" => v.cos(),
                        "tan" => v.tan(),
                        "asin" => v.asin(),
                        "acos" => v.acos(),
                        "atan" => v.atan(),
                        "sinh" => v.sinh(),
                        "cosh" => v.cosh(),
                        "tanh" => v.tanh(),
                        _ => v.signum(),
                    };
                    if value.is_finite() { num(value) } else { f(name, a) }
                }
                ("sqrt", _) => normalize(pow(a, num(0.5))),
                ("ln", F("exp", inner)) => (**inner).clone(),
                _ => f(name, a),
            }
        }
        Pow(b, x) => {
            let (b, x) = (*b, *x);
            match (&b, &x) {
                // e^u as exp(u), from models written with e
                (Num(v), _) if *v == std::f64::consts::E => normalize(f("exp", x)),
                (_, Num(v)) if *v == 0.0 => num(1.0),
                (_, Num(v)) if *v == 1.0 => b,
                (Num(v), _) if *v == 1.0 => num(1.0),
                (Num(u), Num(v)) if u.powf(*v).is_finite() && (*u > 0.0 || is_int(*v)) => num(u.powf(*v)),
                // (c^g)^n = c^(g n) and (a b)^n = a^n b^n for whole n
                (Pow(c, g), Num(v)) if is_int(*v) => {
                    normalize(pow((**c).clone(), normalize(Mul(vec![(**g).clone(), x.clone()]))))
                }
                (Mul(factors), Num(v)) if is_int(*v) => {
                    normalize(Mul(factors.iter().map(|g| normalize(pow(g.clone(), x.clone()))).collect()))
                }
                (F("exp", a), _) => normalize(f("exp", normalize(Mul(vec![(**a).clone(), x.clone()])))),
                _ => pow(b, x),
            }
        }
        Mul(a) => {
            let mut coefficient = 1.0;
            let mut factors: Vec<(E, E)> = Vec::new();
            let mut exponents: Vec<E> = Vec::new();
            let mut queue: Vec<E> = a;
            while let Some(g) = queue.pop() {
                match g {
                    Num(v) => coefficient *= v,
                    Mul(inner) => queue.extend(inner),
                    F("exp", inner) => exponents.push(*inner),
                    other => {
                        let (base, exponent) = base_exp(other);
                        if let Some(slot) = factors.iter_mut().find(|(b, _)| *b == base) {
                            slot.1 = Add(vec![slot.1.clone(), exponent]);
                        } else {
                            factors.push((base, exponent));
                        }
                    }
                }
            }
            if coefficient == 0.0 {
                return num(0.0);
            }
            let mut out: Vec<E> = Vec::new();
            for (base, exponent) in factors {
                match normalize(pow(base, normalize(exponent))) {
                    Num(v) => coefficient *= v,
                    Mul(inner) => out.extend(inner.into_iter().filter_map(|g| match g {
                        Num(v) => {
                            coefficient *= v;
                            None
                        }
                        g => Some(g),
                    })),
                    g => out.push(g),
                }
            }
            // e^a e^b = e^(a + b)
            if !exponents.is_empty() {
                match normalize(f("exp", normalize(Add(exponents)))) {
                    Num(v) => coefficient *= v,
                    g => out.push(g),
                }
            }
            if coefficient == 0.0 {
                return num(0.0);
            }
            out.sort_by(order);
            if coefficient != 1.0 || out.is_empty() {
                out.insert(0, num(coefficient));
            }
            if out.len() == 1 { out.remove(0) } else { Mul(out) }
        }
        Add(a) => {
            let mut constant = 0.0;
            let mut terms: Vec<(f64, E)> = Vec::new();
            let mut queue: Vec<E> = a;
            while let Some(t) = queue.pop() {
                match t {
                    Num(v) => constant += v,
                    Add(inner) => queue.extend(inner),
                    other => {
                        let (c, rest) = split(other);
                        if let Some(slot) = terms.iter_mut().find(|(_, r)| *r == rest) {
                            slot.0 += c;
                        } else {
                            terms.push((c, rest));
                        }
                    }
                }
            }
            let mut out: Vec<E> = terms
                .into_iter()
                .filter(|(c, _)| *c != 0.0)
                .map(|(c, rest)| if c == 1.0 { rest } else { normalize(Mul(vec![num(c), rest])) })
                .collect();
            // terms with x first, like a x + b
            out.sort_by(|a, b| depends(b).cmp(&depends(a)).then_with(|| order(a, b)));
            if constant != 0.0 {
                out.push(num(constant));
            }
            match out.len() {
                0 => num(0.0),
                1 => out.remove(0),
                _ => Add(out),
            }
        }
    }
}

fn size(e: &E) -> usize {
    match e {
        Num(_) | X | P(_) => 1,
        Add(a) | Mul(a) => 1 + a.iter().map(size).sum::<usize>(),
        Pow(b, x) => 1 + size(b) + size(x),
        F(_, a) => 1 + size(a),
    }
}

/// Products of sums multiplied out, for collecting the numerator of a common fraction.
fn expand(e: &E) -> E {
    match e {
        Add(a) => normalize(Add(a.iter().map(expand).collect())),
        Mul(a) => {
            let mut terms = vec![num(1.0)];
            for g in a {
                let parts = match expand(g) {
                    Add(inner) => inner,
                    other => vec![other],
                };
                terms = terms
                    .iter()
                    .flat_map(|t| parts.iter().map(move |p| normalize(Mul(vec![t.clone(), p.clone()]))))
                    .collect();
            }
            normalize(Add(terms))
        }
        Pow(b, x) => match (&**b, &**x) {
            (Add(_), Num(n)) if is_int(*n) && *n > 1.0 && *n <= 4.0 => {
                expand(&Mul((0..*n as usize).map(|_| (**b).clone()).collect()))
            }
            _ => e.clone(),
        },
        _ => e.clone(),
    }
}

/// The denominator factors (negative whole exponents) of a term, as (base, power).
fn denominators(term: &E) -> Vec<(E, f64)> {
    let factors = match term {
        Mul(a) => a.clone(),
        other => vec![other.clone()],
    };
    factors
        .into_iter()
        .filter_map(|g| match g {
            Pow(b, x) => match *x {
                Num(v) if v < 0.0 && is_int(v) => Some((*b, -v)),
                _ => None,
            },
            _ => None,
        })
        .collect()
}

/// A sum of fractions over their common denominator, if that is shorter.
fn together(e: E) -> E {
    let e = match e {
        Add(a) => Add(a.into_iter().map(together).collect()),
        Mul(a) => Mul(a.into_iter().map(together).collect()),
        Pow(b, x) => pow(together(*b), *x),
        F(name, a) => f(name, together(*a)),
        other => other,
    };
    let terms = match &e {
        Add(a) => a.clone(),
        _ => return e,
    };
    let mut common: Vec<(E, f64)> = Vec::new();
    for term in &terms {
        for (base, power) in denominators(term) {
            match common.iter_mut().find(|(b, _)| *b == base) {
                Some(slot) => slot.1 = slot.1.max(power),
                None => common.push((base, power)),
            }
        }
    }
    if common.is_empty() {
        return e;
    }
    let denominator = Mul(common.iter().map(|(b, p)| pow(b.clone(), num(*p))).collect());
    let numerator = expand(&simplify(Add(terms.iter().map(|t| Mul(vec![t.clone(), denominator.clone()])).collect())));
    let combined = simplify(Mul(vec![
        numerator,
        Mul(common.iter().map(|(b, p)| pow(b.clone(), num(-*p))).collect()),
    ]));
    if size(&combined) < size(&e) { combined } else { e }
}

/// The simplified derivative of `e` with respect to x.
pub fn differentiate(e: &E) -> E {
    together(simplify(derivative(&simplify(e.clone()))))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn eval(e: &E, x: f64, p: &[f64]) -> f64 {
        match e {
            Num(v) => *v,
            X => x,
            P(i) => p[*i],
            Add(a) => a.iter().map(|g| eval(g, x, p)).sum(),
            Mul(a) => a.iter().map(|g| eval(g, x, p)).product(),
            Pow(b, y) => eval(b, x, p).powf(eval(y, x, p)),
            F(name, a) => {
                let v = eval(a, x, p);
                match *name {
                    "exp" => v.exp(),
                    "ln" => v.ln(),
                    "sqrt" => v.sqrt(),
                    "abs" => v.abs(),
                    "sin" => v.sin(),
                    "cos" => v.cos(),
                    "tan" => v.tan(),
                    "asin" => v.asin(),
                    "acos" => v.acos(),
                    "atan" => v.atan(),
                    "sinh" => v.sinh(),
                    "cosh" => v.cosh(),
                    "tanh" => v.tanh(),
                    _ => v.signum(),
                }
            }
        }
    }

    fn x() -> E {
        X
    }
    fn p(i: usize) -> E {
        P(i)
    }

    /// The derivative agrees with a central difference at a few points.
    fn check(e: E, params: &[f64], xs: &[f64]) -> E {
        let d = differentiate(&e);
        for &x0 in xs {
            let h = 1e-6 * x0.abs().max(1.0);
            let numeric = (eval(&e, x0 + h, params) - eval(&e, x0 - h, params)) / (2.0 * h);
            let exact = eval(&d, x0, params);
            assert!((numeric - exact).abs() <= 1e-6 * numeric.abs().max(1.0), "{d:?} at {x0}: {exact} vs {numeric}");
        }
        d
    }

    #[test]
    fn derivatives_match_central_differences() {
        // Michaelis–Menten: V S / (K + S) → V K / (K + S)²
        let mm = Mul(vec![p(0), x(), pow(Add(vec![p(1), x()]), num(-1.0))]);
        let d = check(mm, &[4.9, 2.1], &[0.5, 3.0, 20.0]);
        assert_eq!(d, Mul(vec![p(0), p(1), pow(Add(vec![x(), p(1)]), num(-2.0))]));
        // a x² + b x + c → 2 a x + b
        let quad = Add(vec![Mul(vec![p(0), pow(x(), num(2.0))]), Mul(vec![p(1), x()]), p(2)]);
        assert_eq!(check(quad, &[1.5, -2.0, 3.0], &[-1.0, 2.0]), Add(vec![Mul(vec![num(2.0), p(0), x()]), p(1)]));
        // a ln x + b → a / x
        let log = Add(vec![Mul(vec![p(0), f("ln", x())]), p(1)]);
        assert_eq!(check(log, &[2.0, 1.0], &[0.5, 4.0]), Mul(vec![p(0), pow(x(), num(-1.0))]));
        // Gaussian, logistic, dose-response, Gompertz-like, power with a parameter exponent
        let gauss = Mul(vec![
            p(0),
            f("exp", Mul(vec![num(-0.5), pow(Add(vec![x(), neg(p(1))]), num(2.0)), pow(p(2), num(-2.0))])),
        ]);
        check(gauss, &[1.2, 450.0, 12.0], &[430.0, 450.0, 470.0]);
        let logistic = Mul(vec![p(0), pow(Add(vec![num(1.0), f("exp", Mul(vec![num(-1.0), p(1), Add(vec![x(), neg(p(2))])]))]), num(-1.0))]);
        check(logistic, &[1.8, 0.9, 6.0], &[2.0, 6.0, 9.0]);
        let dose = Add(vec![
            p(0),
            Mul(vec![Add(vec![p(1), neg(p(0))]), pow(Add(vec![num(1.0), pow(Mul(vec![p(2), pow(x(), num(-1.0))]), p(3))]), num(-1.0))]),
        ]);
        check(dose, &[5.0, 95.0, 1.2, 1.1], &[0.1, 1.0, 10.0]);
        let gompertz = Mul(vec![
            p(0),
            f("exp", neg(f("exp", Add(vec![Mul(vec![p(1), num(std::f64::consts::E), pow(p(0), num(-1.0)), Add(vec![p(2), neg(x())])]), num(1.0)])))),
        ]);
        let d = check(gompertz, &[4.2, 0.61, 2.5], &[1.0, 5.0, 10.0]);
        // A cancels: μ e e^(...) e^(−e^(...)) has no A outside the exponents
        assert!(!matches!(&d, Mul(a) if a.contains(&p(0))), "{d:?}");
        check(Mul(vec![p(0), pow(x(), p(1))]), &[3.0, -0.5], &[0.5, 2.0]);
        // A e^(-k t): e as a number becomes exp, after the parameters
        let decay = Mul(vec![p(0), pow(num(std::f64::consts::E), neg(Mul(vec![p(1), x()])))]);
        let d = check(decay, &[4.2, 0.6], &[0.0, 2.0]);
        assert_eq!(d, Mul(vec![num(-1.0), p(0), p(1), f("exp", Mul(vec![num(-1.0), p(1), x()]))]));
        check(pow(x(), x()), &[], &[0.5, 2.0]);
        check(Mul(vec![p(0), f("sin", Mul(vec![p(1), x()])), f("sqrt", x()), f("atan", x())]), &[2.0, 3.0], &[0.3, 1.7]);
    }

    #[test]
    fn constants_and_cleanup() {
        assert_eq!(differentiate(&Add(vec![Mul(vec![p(0), x()]), p(1)])), p(0));
        assert_eq!(differentiate(&p(0)), num(0.0));
        assert_eq!(simplify(Add(vec![x(), x(), Mul(vec![num(-2.0), x()])])), num(0.0));
        assert_eq!(simplify(Mul(vec![x(), pow(x(), num(-1.0))])), num(1.0));
    }

    /// cargo test --release timing -- --ignored --nocapture
    #[test]
    #[ignore]
    fn timing() {
        let gompertz = Mul(vec![
            p(0),
            f("exp", neg(f("exp", Add(vec![Mul(vec![p(1), num(std::f64::consts::E), pow(p(0), num(-1.0)), Add(vec![p(2), neg(x())])]), num(1.0)])))),
        ]);
        let dose = Add(vec![
            p(0),
            Mul(vec![Add(vec![p(1), neg(p(0))]), pow(Add(vec![num(1.0), pow(Mul(vec![p(2), pow(x(), num(-1.0))]), p(3))]), num(-1.0))]),
        ]);
        let mm = Mul(vec![p(0), x(), pow(Add(vec![p(1), x()]), num(-1.0))]);
        let start = std::time::Instant::now();
        for _ in 0..20 {
            for e in [&gompertz, &dose, &mm] {
                let d = differentiate(e);
                let _ = differentiate(&d);
            }
        }
        println!("{:.3} ms per derivative", start.elapsed().as_secs_f64() * 1000.0 / 120.0);
    }
}
