//! Curve fitting with the `levenberg-marquardt` crate.

use crate::expr::Tape;
use crate::model::Model;
use levenberg_marquardt::{LeastSquaresProblem, LevenbergMarquardt};
use nalgebra::{storage::Owned, DMatrix, DVector, Dyn};

pub struct Problem<'a> {
    pub model: &'a Model,
    pub x: &'a [f64],
    pub y: &'a [f64],
    pub xerr: Option<&'a [f64]>,
    pub yerr: Option<&'a [f64]>,
    pub guess: Vec<f64>,
    pub guessed: Vec<bool>,
    pub max_iterations: usize,
    pub tolerance: f64,
}

#[derive(Clone, Debug)]
pub struct Fit {
    pub params: Vec<f64>,
    pub covariance: Vec<Vec<f64>>,
    pub chi2: f64,
    pub converged: bool,
    pub evaluations: usize,
    pub method: String,
    pub weighted: bool,
    pub fitted: Vec<f64>,
}

const INVALID: f64 = 1e100;

struct Curve<'a> {
    tape: &'a Tape,
    x: &'a [f64],
    y: &'a [f64],
    sqrt_w: Vec<f64>,
    p: DVector<f64>,
}

impl Curve<'_> {
    fn value(&self, i: usize, vals: &mut [f64]) -> f64 {
        self.tape.forward(self.x[i], self.p.as_slice(), vals)
    }
}

impl LeastSquaresProblem<f64, Dyn, Dyn> for Curve<'_> {
    type ResidualStorage = Owned<f64, Dyn>;
    type JacobianStorage = Owned<f64, Dyn, Dyn>;
    type ParameterStorage = Owned<f64, Dyn>;

    fn set_params(&mut self, p: &DVector<f64>) {
        self.p.copy_from(p);
    }

    fn params(&self) -> DVector<f64> {
        self.p.clone()
    }

    fn residuals(&self) -> Option<DVector<f64>> {
        let mut vals = vec![0.0; self.tape.nodes.len()];
        Some(DVector::from_fn(self.x.len(), |i, _| {
            let r = self.sqrt_w[i] * (self.value(i, &mut vals) - self.y[i]);
            if r.is_finite() { r } else { INVALID }
        }))
    }

    fn jacobian(&self) -> Option<DMatrix<f64>> {
        let m = self.tape.n_params;
        let mut vals = vec![0.0; self.tape.nodes.len()];
        let mut adj = vec![0.0; self.tape.nodes.len()];
        let mut grad = vec![0.0; m];
        let mut jac = DMatrix::zeros(self.x.len(), m);
        for i in 0..self.x.len() {
            self.tape
                .gradient(self.x[i], self.p.as_slice(), &mut vals, &mut adj, &mut grad);
            for j in 0..m {
                let d = self.sqrt_w[i] * grad[j];
                jac[(i, j)] = if d.is_finite() { d } else { 0.0 };
            }
        }
        Some(jac)
    }
}

struct Run {
    params: Vec<f64>,
    chi2: f64,
    converged: bool,
    evaluations: usize,
}

struct Rng(u64);
impl Rng {
    fn next(&mut self) -> f64 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        (self.0 >> 11) as f64 / (1u64 << 53) as f64
    }
    fn uniform(&mut self, lo: f64, hi: f64) -> f64 {
        lo + (hi - lo) * self.next()
    }
}

impl<'a> Problem<'a> {
    fn curve(&self, p: &[f64], w: &[f64]) -> Curve<'a> {
        Curve {
            tape: &self.model.tape,
            x: self.x,
            y: self.y,
            sqrt_w: w.iter().map(|w| w.sqrt()).collect(),
            p: DVector::from_column_slice(p),
        }
    }

    fn chi2(&self, p: &[f64], w: &[f64]) -> f64 {
        let mut vals = vec![0.0; self.model.tape.nodes.len()];
        let total: f64 = (0..self.x.len())
            .map(|i| {
                let r = self.model.tape.forward(self.x[i], p, &mut vals) - self.y[i];
                w[i] * r * r
            })
            .sum();
        if total.is_finite() { total } else { f64::INFINITY }
    }

    fn lm(&self, p0: &[f64], w: &[f64], patience: usize) -> Run {
        let tol = self.tolerance;
        let solver = LevenbergMarquardt::new()
            .with_ftol(tol)
            .with_xtol(tol)
            .with_gtol(tol * 1e-2)
            .with_patience(patience.max(1));
        let (curve, report) = solver.minimize(self.curve(p0, w));
        let params: Vec<f64> = curve.p.iter().copied().collect();
        let chi2 = self.chi2(&params, w);
        Run {
            converged: report.termination.was_successful() && chi2.is_finite(),
            params,
            chi2,
            evaluations: report.number_of_evaluations,
        }
    }

    fn multistart(&self, w: &[f64]) -> Run {
        let m = self.model.tape.n_params;
        let mut best = self.lm(&self.guess, w, self.max_iterations);
        let mut evaluations = best.evaluations;
        let mut rng = Rng(0x9E37_79B9_7F4A_7C15);
        for _ in 0..24 + 8 * m {
            let start: Vec<f64> = (0..m)
                .map(|j| {
                    if self.guessed[j] {
                        self.guess[j] * 10f64.powf(rng.uniform(-1.0, 1.0))
                    } else {
                        let sign = if rng.next() < 0.75 { 1.0 } else { -1.0 };
                        sign * 10f64.powf(rng.uniform(-3.0, 3.0))
                    }
                })
                .collect();
            let candidate = self.lm(&start, w, 30);
            evaluations += candidate.evaluations;
            if candidate.chi2 < best.chi2 * (1.0 - 1e-9) {
                best = candidate;
            }
        }
        // finish the best candidate with the full budget
        let refined = self.lm(&best.params, w, self.max_iterations);
        evaluations += refined.evaluations;
        if refined.chi2 <= best.chi2 {
            best = refined;
        }
        best.evaluations = evaluations;
        best
    }

    fn effective_weights(&self, p: &[f64]) -> Vec<f64> {
        let n = self.x.len();
        let mut vals = vec![0.0; self.model.tape.nodes.len()];
        let mut adj = vec![0.0; self.model.tape.nodes.len()];
        let mut grad = vec![0.0; self.model.tape.n_params];
        let var: Vec<f64> = (0..n)
            .map(|i| {
                let sy = self.yerr.map_or(0.0, |e| e[i]);
                let sx = self.xerr.map_or(0.0, |e| {
                    let (_, dfdx) = self.model.tape.gradient(self.x[i], p, &mut vals, &mut adj, &mut grad);
                    if dfdx.is_finite() { e[i] * dfdx } else { 0.0 }
                });
                sy * sy + sx * sx
            })
            .collect();
        let floor = var.iter().cloned().fold(0.0, f64::max) * 1e-12;
        var.iter().map(|v| 1.0 / v.max(floor).max(f64::MIN_POSITIVE)).collect()
    }

    pub fn solve(&self) -> Result<Fit, String> {
        let n = self.x.len();
        let m = self.model.tape.n_params;
        let weighted = self.xerr.is_some() || self.yerr.is_some();

        let mut w: Vec<f64> = match self.yerr {
            Some(e) => e.iter().map(|s| 1.0 / (s * s)).collect(),
            None => vec![1.0; n],
        };
        // Presets start from their linearised/exact guess, with the
        // parameters the user gave a start value for replaced. Custom models
        // (or a preset whose start fails) try many points, including the
        // user's start values.
        let preset_run = self
            .model
            .guess(self.x, self.y)
            .map(|g| {
                g.iter()
                    .zip(&self.guess)
                    .zip(&self.guessed)
                    .map(|((&auto, &user), &given)| if given { user } else { auto })
                    .collect::<Vec<f64>>()
            })
            .map(|start| self.lm(&start, &w, self.max_iterations))
            .filter(|r| r.chi2.is_finite());
        let mut run = match preset_run {
            Some(run) => run,
            None => self.multistart(&w),
        };
        if !run.chi2.is_finite() {
            return Err("could not evaluate the model on the data for any parameter values. \
                        Check the model or provide a starting point with `guess`."
                .into());
        }
        let method = if self.xerr.is_some() {
            for _ in 0..50 {
                w = self.effective_weights(&run.params);
                let next = self.lm(&run.params, &w, self.max_iterations);
                let change = next
                    .params
                    .iter()
                    .zip(&run.params)
                    .map(|(a, b)| (a - b).abs() / (b.abs() + 1e-300))
                    .fold(0.0, f64::max);
                run = Run { evaluations: run.evaluations + next.evaluations, ..next };
                if change < 1e-10 {
                    break;
                }
            }
            w = self.effective_weights(&run.params);
            run.chi2 = self.chi2(&run.params, &w);
            "effective variance".to_string()
        } else if weighted {
            "weighted least squares".to_string()
        } else {
            "ordinary least squares".to_string()
        };

        // covariance (JᵀWJ)⁻¹, scaled by s² = χ²/dof for unweighted fits
        let jac = self.curve(&run.params, &w).jacobian().expect("jacobian is always computed");
        let mut covariance = (jac.transpose() * &jac)
            .try_inverse()
            .unwrap_or_else(|| DMatrix::from_element(m, m, f64::NAN));
        if !weighted {
            let dof = n as f64 - m as f64;
            covariance *= if dof > 0.0 { run.chi2 / dof } else { f64::NAN };
        }
        let mut vals = self.model.workspace();
        let fitted = self.x.iter().map(|&x| self.model.eval(x, &run.params, &mut vals)).collect();
        Ok(Fit {
            fitted,
            covariance: (0..m).map(|i| (0..m).map(|j| covariance[(i, j)]).collect()).collect(),
            params: run.params,
            chi2: run.chi2,
            converged: run.converged,
            evaluations: run.evaluations,
            method,
            weighted,
        })
    }
}
