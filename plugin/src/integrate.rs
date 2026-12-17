//! Definite integrals of a model and of its gradient with respect to the parameters, for areas under
//! fitted curves with their uncertainty: adaptive Gauss–Kronrod quadrature (7/15 points).

use crate::model::Model;

const XGK: [f64; 8] = [
    0.991455371120812639206854697526329,
    0.949107912342758524526189684047851,
    0.864864423359769072789712788640926,
    0.741531185599394439863864773280788,
    0.586087235467691130294144845693013,
    0.405845151377397166906606412076961,
    0.207784955007898467600689403773245,
    0.0,
];
const WGK: [f64; 8] = [
    0.022935322010529224963732008058970,
    0.063092092629978553290700663189204,
    0.104790010322250183839876322541518,
    0.140653259715525918745189590510238,
    0.169004726639267902826583426598550,
    0.190350578064785409913256402421014,
    0.204432940075298892414161999234649,
    0.209482141084727828012999174891714,
];
// the 7-point Gauss weights, at XGK[1], XGK[3], XGK[5] and XGK[7]
const WG: [f64; 4] = [
    0.129484966168869693270611432679082,
    0.279705391489276667901467771423780,
    0.381830050505118944950369775488975,
    0.417959183673469387755102040816327,
];

pub struct Integral {
    pub value: f64,
    /// ∫ ∂f/∂p_j dx
    pub gradient: Vec<f64>,
    pub error: f64,
    pub converged: bool,
}

struct Piece {
    a: f64,
    b: f64,
    sum: Vec<f64>,
}

/// The integral of `(f, ∂f/∂p)` over [a, b] with one Kronrod rule, and its error estimate (per component).
fn rule(model: &Model, p: &[f64], a: f64, b: f64, work: &mut Work) -> Result<(Vec<f64>, Vec<f64>), String> {
    let (centre, half) = (0.5 * (a + b), 0.5 * (b - a));
    let n = p.len() + 1;
    let mut kronrod = vec![0.0; n];
    let mut gauss = vec![0.0; n];
    for (k, &node) in XGK.iter().enumerate() {
        let signs: &[f64] = if node == 0.0 { &[1.0] } else { &[1.0, -1.0] };
        for &s in signs {
            let x = centre + s * half * node;
            let (f, _) = model.tape.gradient(x, p, &mut work.vals, &mut work.adj, &mut work.grad);
            if !f.is_finite() {
                return Err(format!("the function is not finite at x = {x}, between the bounds of the integral"));
            }
            if work.grad.iter().any(|g| !g.is_finite()) {
                return Err(format!(
                    "the uncertainty of the integral is not defined: the function changes infinitely with a parameter at x = {x}, e.g. an exponent for negative x"
                ));
            }
            let values = std::iter::once(f).chain(work.grad.iter().copied());
            for (j, v) in values.enumerate() {
                kronrod[j] += WGK[k] * v;
                if k % 2 == 1 {
                    gauss[j] += WG[k / 2] * v;
                }
            }
        }
    }
    let sum: Vec<f64> = kronrod.iter().map(|v| v * half).collect();
    let error = kronrod.iter().zip(&gauss).map(|(k, g)| ((k - g) * half).abs()).collect();
    Ok((sum, error))
}

struct Work {
    vals: Vec<f64>,
    adj: Vec<f64>,
    grad: Vec<f64>,
}

/// ∫_a^b f(x) dx and ∫_a^b ∂f/∂p dx; b < a gives the negative of the integral from b to a.
pub fn integrate(model: &Model, p: &[f64], a: f64, b: f64) -> Result<Integral, String> {
    let n = p.len() + 1;
    if a == b {
        return Ok(Integral { value: 0.0, gradient: vec![0.0; n - 1], error: 0.0, converged: true });
    }
    let (lo, hi, sign) = if a < b { (a, b, 1.0) } else { (b, a, -1.0) };
    let mut work = Work { vals: model.workspace(), adj: model.workspace(), grad: vec![0.0; p.len()] };
    let (sum, error) = rule(model, p, lo, hi, &mut work)?;
    let mut pieces = vec![Piece { a: lo, b: hi, sum }];
    let mut errors = vec![error];
    let mut converged = false;
    for _ in 0..2000 {
        // each component to 1e-10 of its size (or of the largest component's, for ones close to 0)
        let total: Vec<f64> = (0..n).map(|j| pieces.iter().map(|q| q.sum[j]).sum()).collect();
        let scale = total.iter().fold(0.0f64, |m, v| m.max(v.abs())).max(1e-300);
        let tolerance: Vec<f64> = total.iter().map(|v| 1e-10 * v.abs().max(1e-6 * scale)).collect();
        let error: Vec<f64> = (0..n).map(|j| errors.iter().map(|e| e[j]).sum()).collect();
        if error.iter().zip(&tolerance).all(|(e, t)| e <= t) {
            converged = true;
            break;
        }
        // split the piece with the largest error relative to the tolerance
        let worst = (0..pieces.len())
            .max_by(|&i, &k| {
                let r = |m: usize| errors[m].iter().zip(&tolerance).map(|(e, t)| e / t).fold(0.0f64, f64::max);
                r(i).total_cmp(&r(k))
            })
            .unwrap();
        let piece = pieces.swap_remove(worst);
        errors.swap_remove(worst);
        let mid = 0.5 * (piece.a + piece.b);
        if mid <= piece.a || mid >= piece.b {
            break;
        }
        for (a, b) in [(piece.a, mid), (mid, piece.b)] {
            let (sum, error) = rule(model, p, a, b, &mut work)?;
            pieces.push(Piece { a, b, sum });
            errors.push(error);
        }
    }
    let total: Vec<f64> = (0..n).map(|j| pieces.iter().map(|q| q.sum[j]).sum::<f64>() * sign).collect();
    Ok(Integral {
        value: total[0],
        gradient: total[1..].to_vec(),
        error: errors.iter().map(|e| e[0]).sum(),
        converged,
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::model::Kind;

    #[test]
    fn integrals_and_gradients() {
        // ∫_0^2 (a x² + b x + c) dx = 8a/3 + 2b + 2c, gradient (8/3, 2, 2)
        let quad = Model::preset(Kind::Polynomial(2));
        let r = integrate(&quad, &[1.5, -2.0, 0.5], 0.0, 2.0).unwrap();
        assert!((r.value - (4.0 - 4.0 + 1.0)).abs() < 1e-12, "{}", r.value);
        for (g, want) in r.gradient.iter().zip([8.0 / 3.0, 2.0, 2.0]) {
            assert!((g - want).abs() < 1e-12);
        }
        assert!(r.converged);
        // ∫_0^T a e^(b x) dx = a (e^(bT) − 1)/b; reversed bounds give the negative
        let exp = Model::preset(Kind::Exponential);
        let (a, b, t) = (2.0, -0.3, 5.0);
        let r = integrate(&exp, &[a, b], 0.0, t).unwrap();
        let want = a * ((b * t).exp() - 1.0) / b;
        assert!((r.value - want).abs() < 1e-12 * want.abs());
        let db = a * (t * (b * t).exp() * b - ((b * t).exp() - 1.0)) / (b * b);
        assert!((r.gradient[1] - db).abs() < 1e-10 * db.abs(), "{} {db}", r.gradient[1]);
        assert!((integrate(&exp, &[a, b], t, 0.0).unwrap().value + want).abs() < 1e-12);
        // a ln x near its singularity at 0: ∫_0^1 ln x dx = −1
        let log = Model::preset(Kind::Logarithmic);
        let r = integrate(&log, &[1.0, 0.0], 0.0, 1.0).unwrap();
        assert!((r.value + 1.0).abs() < 1e-8, "{}", r.value);
    }
}
