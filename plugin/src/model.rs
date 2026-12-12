//! Models: the built-in presets and custom expression trees from Typst.
//!
//! Model description (CBOR map):
//!   {preset: "polynomial", degree: 2} | {preset: "exponential"}
//!   {preset: "logarithmic"} | {preset: "power"}
//!   {expr: <tree>, params: <number of parameters>}

use crate::expr::{as_f64, Builder, Op, Tape};
use ciborium::Value;
use nalgebra::{DMatrix, DVector};

#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Kind {
    /// y = p0 x^d + p1 x^(d-1) + ... + pd
    Polynomial(usize),
    /// y = a e^(b x)
    Exponential,
    /// y = a ln(x) + b
    Logarithmic,
    /// y = a x^b
    Power,
    Custom,
}

pub struct Model {
    pub tape: Tape,
    pub kind: Kind,
}

pub fn field<'a>(map: &'a [(Value, Value)], key: &str) -> Option<&'a Value> {
    map.iter()
        .find(|(k, _)| matches!(k, Value::Text(t) if t == key))
        .map(|(_, v)| v)
        .filter(|v| !v.is_null())
}

impl Model {
    pub fn preset(kind: Kind) -> Model {
        let mut b = Builder::default();
        let n_params = match kind {
            Kind::Polynomial(degree) => {
                // Horner: ((p0 x + p1) x + p2) ...
                let mut acc = b.p(0);
                for j in 1..=degree {
                    let x = b.x();
                    let product = b.op(Op::Mul, vec![acc, x]);
                    let p = b.p(j);
                    acc = b.op(Op::Add, vec![product, p]);
                }
                degree + 1
            }
            Kind::Exponential => {
                let (a, bb, x) = (b.p(0), b.p(1), b.x());
                let bx = b.op(Op::Mul, vec![bb, x]);
                let e = b.op(Op::Exp, vec![bx]);
                b.op(Op::Mul, vec![a, e]);
                2
            }
            Kind::Logarithmic => {
                let (a, x) = (b.p(0), b.x());
                let ln = b.op(Op::Ln, vec![x]);
                let term = b.op(Op::Mul, vec![a, ln]);
                let c = b.p(1);
                b.op(Op::Add, vec![term, c]);
                2
            }
            Kind::Power => {
                let (a, x, bb) = (b.p(0), b.x(), b.p(1));
                let pow = b.op(Op::Pow, vec![x, bb]);
                b.op(Op::Mul, vec![a, pow]);
                2
            }
            Kind::Custom => unreachable!("custom models come from Typst"),
        };
        Model { tape: b.finish(n_params), kind }
    }

    pub fn from_value(value: &Value) -> Result<Model, String> {
        let map = match value {
            Value::Map(m) => m.as_slice(),
            _ => return Err("the model must be a map".into()),
        };
        if let Some(Value::Text(name)) = field(map, "preset") {
            let kind = match name.as_str() {
                "polynomial" => {
                    let degree = field(map, "degree").and_then(as_f64).ok_or("polynomial without `degree`")?;
                    if degree < 1.0 || degree.fract() != 0.0 {
                        return Err(format!("invalid polynomial degree {degree}"));
                    }
                    Kind::Polynomial(degree as usize)
                }
                "exponential" => Kind::Exponential,
                "logarithmic" => Kind::Logarithmic,
                "power" => Kind::Power,
                other => return Err(format!("unknown preset \"{other}\"")),
            };
            return Ok(Model::preset(kind));
        }
        let n_params = field(map, "params").and_then(as_f64).ok_or("missing `params`")? as usize;
        if n_params == 0 {
            return Err("zero-fit: the model has no parameters to fit.".into());
        }
        let tape = Tape::from_value(field(map, "expr").ok_or("missing `expr`")?, n_params)?;
        Ok(Model { tape, kind: Kind::Custom })
    }

    pub fn n_params(&self) -> usize {
        self.tape.n_params
    }

    pub fn eval(&self, x: f64, p: &[f64], vals: &mut [f64]) -> f64 {
        self.tape.forward(x, p, vals)
    }

    pub fn workspace(&self) -> Vec<f64> {
        vec![0.0; self.tape.nodes.len()]
    }

    /// Reject data the model cannot be fitted to, with a helpful message.
    pub fn check(&self, x: &[f64]) -> Result<(), String> {
        let distinct = {
            let mut sorted = x.to_vec();
            sorted.sort_by(f64::total_cmp);
            sorted.dedup();
            sorted.len()
        };
        let positive = |name: &str| {
            if x.iter().all(|&v| v > 0.0) {
                Ok(())
            } else {
                Err(format!("zero-fit: a {name} regression needs all x values to be positive."))
            }
        };
        match self.kind {
            Kind::Polynomial(d) if distinct <= d => Err(format!(
                "zero-fit: a degree {d} polynomial needs at least {} distinct x values.",
                d + 1
            )),
            Kind::Logarithmic => {
                positive("logarithmic")?;
                if distinct < 2 {
                    return Err("zero-fit: a logarithmic regression needs at least 2 distinct x values.".into());
                }
                Ok(())
            }
            Kind::Power => positive("power"),
            _ => Ok(()),
        }
    }

    /// Starting parameters for the presets: the exact least-squares solution
    /// for models linear in their parameters, the linearised fit otherwise.
    pub fn guess(&self, x: &[f64], y: &[f64]) -> Option<Vec<f64>> {
        let n = x.len() as f64;
        let mean_y = y.iter().sum::<f64>() / n;
        let same_sign = y.iter().all(|&v| v > 0.0) || y.iter().all(|&v| v < 0.0);
        let sign = if y.first().is_some_and(|&v| v < 0.0) { -1.0 } else { 1.0 };
        match self.kind {
            Kind::Polynomial(d) => {
                let columns = (0..=d).map(|j| x.iter().map(|v| v.powi((d - j) as i32)).collect()).collect();
                least_squares(columns, y)
            }
            Kind::Logarithmic => least_squares(vec![x.iter().map(|v| v.ln()).collect(), vec![1.0; x.len()]], y),
            Kind::Exponential if same_sign => {
                let ln_y: Vec<f64> = y.iter().map(|v| v.abs().ln()).collect();
                let line = least_squares(vec![x.to_vec(), vec![1.0; x.len()]], &ln_y)?;
                Some(vec![sign * line[1].exp(), line[0]])
            }
            Kind::Exponential => Some(vec![mean_y, 0.0]),
            Kind::Power if same_sign => {
                let ln_x: Vec<f64> = x.iter().map(|v| v.ln()).collect();
                let ln_y: Vec<f64> = y.iter().map(|v| v.abs().ln()).collect();
                let line = least_squares(vec![ln_x, vec![1.0; x.len()]], &ln_y)?;
                Some(vec![sign * line[1].exp(), line[0]])
            }
            Kind::Power => Some(vec![mean_y, 1.0]),
            Kind::Custom => None,
        }
    }

    /// x with f(x) = y in closed form: Some(nan) if there is none, None if
    /// the model has no closed-form inverse.
    pub fn inverse(&self, p: &[f64], y: f64) -> Option<f64> {
        let x = match self.kind {
            Kind::Polynomial(1) => (y - p[1]) / p[0],
            Kind::Exponential => (y / p[0]).ln() / p[1],
            Kind::Logarithmic => ((y - p[1]) / p[0]).exp(),
            Kind::Power => (y / p[0]).powf(1.0 / p[1]),
            _ => return None,
        };
        Some(if x.is_finite() { x } else { f64::NAN })
    }
}

/// Least squares for y ≈ Σ cⱼ columnⱼ.
fn least_squares(columns: Vec<Vec<f64>>, y: &[f64]) -> Option<Vec<f64>> {
    let (n, m) = (y.len(), columns.len());
    let a = DMatrix::from_fn(n, m, |i, j| columns[j][i]);
    let solution = a.svd(true, true).solve(&DVector::from_column_slice(y), 1e-14).ok()?;
    let solution: Vec<f64> = solution.iter().copied().collect();
    solution.iter().all(|v| v.is_finite()).then_some(solution)
}
