//! The fitted curve with its uncertainty: values, the variance from the covariance of the
//! parameters (J C Jᵀ), slopes and the variance of a new measurement.

use crate::model::Model;

/// The variance of the curve at each x: J C Jᵀ with J = ∂f/∂p by central differences.
pub fn curve_variance(model: &Model, p: &[f64], c: &[Vec<f64>], xs: &[f64]) -> Vec<f64> {
    let mut vals = model.workspace();
    let n = p.len();
    let jacobian: Vec<Vec<f64>> = (0..n)
        .map(|k| {
            let h = 1e-3 * c[k][k].abs().sqrt();
            if h == 0.0 {
                return vec![0.0; xs.len()];
            }
            let (mut up, mut down) = (p.to_vec(), p.to_vec());
            up[k] += h;
            down[k] -= h;
            xs.iter().map(|&x| (model.eval(x, &up, &mut vals) - model.eval(x, &down, &mut vals)) / (2.0 * h)).collect()
        })
        .collect();
    (0..xs.len())
        .map(|i| {
            let mut sum = 0.0;
            for k in 0..n {
                for l in 0..n {
                    sum += jacobian[k][i] * jacobian[l][i] * c[k][l];
                }
            }
            sum
        })
        .collect()
}

/// The slope of the curve at each x; `width` is the width of the measured x range.
pub fn slopes(model: &Model, p: &[f64], xs: &[f64], width: f64) -> Vec<f64> {
    let mut vals = model.workspace();
    xs.iter()
        .map(|&x| {
            let h = if x.is_finite() { 1e-6 * x.abs().max(width) } else { 1.0 };
            (model.eval(x + h, p, &mut vals) - model.eval(x - h, p, &mut vals)) / (2.0 * h)
        })
        .collect()
}

/// The variance of a single new measurement at each x: the uncertainties of the data interpolated
/// linearly in x (`yerr`, and `xerr` times the slope), or the residual variance without them.
pub fn measurement_variance(
    xs: &[f64],
    slopes: &[f64],
    data_x: &[f64],
    yerr: Option<&[f64]>,
    xerr: Option<&[f64]>,
    residuals: &[f64],
    n_params: usize,
) -> Vec<f64> {
    if yerr.is_none() && xerr.is_none() {
        let finite: Vec<f64> = residuals.iter().copied().filter(|r| r.is_finite()).collect();
        let dof = finite.len() as f64 - n_params as f64;
        let s2 = if dof > 0.0 { finite.iter().map(|r| r * r).sum::<f64>() / dof } else { 0.0 };
        return vec![s2; xs.len()];
    }
    let mut order: Vec<usize> = (0..data_x.len()).collect();
    order.sort_by(|&a, &b| data_x[a].total_cmp(&data_x[b]));
    let sorted: Vec<f64> = order.iter().map(|&i| data_x[i]).collect();
    let interpolate = |errors: Option<&[f64]>, x: f64| -> f64 {
        let Some(errors) = errors else { return 0.0 };
        let es: Vec<f64> = order.iter().map(|&i| errors[i]).collect();
        let last = sorted.len() - 1;
        if !x.is_finite() || x <= sorted[0] {
            return es[0];
        }
        if x >= sorted[last] {
            return es[last];
        }
        let j = (1..sorted.len()).find(|&j| sorted[j] >= x).unwrap_or(last);
        let (x0, x1) = (sorted[j - 1], sorted[j]);
        if x1 == x0 {
            es[j]
        } else {
            es[j - 1] + (es[j] - es[j - 1]) * (x - x0) / (x1 - x0)
        }
    };
    xs.iter()
        .zip(slopes)
        .map(|(&x, &slope)| {
            let (ey, ex) = (interpolate(yerr, x), interpolate(xerr, x));
            ey * ey + (slope * ex).powi(2)
        })
        .collect()
}
