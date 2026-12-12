use crate::model::{Kind, Model};
use crate::solver::{Fit, Problem};

pub fn fit(
    model: &Model,
    x: &[f64],
    y: &[f64],
    xerr: Option<&[f64]>,
    yerr: Option<&[f64]>,
    max_iterations: usize,
    tolerance: f64,
) -> Result<Fit, String> {
    let log_x = match model.kind {
        Kind::Exponential => false,
        Kind::Power => true,
        _ => unreachable!("checked by the caller"),
    };
    let name = if log_x { "log-log" } else { "log-linear" };
    let sign = if y.iter().all(|&v| v > 0.0) {
        1.0
    } else if y.iter().all(|&v| v < 0.0) {
        -1.0
    } else {
        return Err(format!(
            "zero-fit: the {name} method needs all y values to be positive (or all negative)."
        ));
    };
    if log_x && !x.iter().all(|&v| v > 0.0) {
        return Err("zero-fit: the log-log method needs all x values to be positive.".into());
    }
    let tx: Vec<f64> = if log_x { x.iter().map(|v| v.ln()).collect() } else { x.to_vec() };
    let ty: Vec<f64> = y.iter().map(|v| (sign * v).ln()).collect();
    let txerr: Option<Vec<f64>> =
        xerr.map(|e| e.iter().zip(x).map(|(s, v)| if log_x { s / v } else { *s }).collect());
    let tyerr: Option<Vec<f64>> = yerr.map(|e| e.iter().zip(y).map(|(s, v)| s / v.abs()).collect());

    let line = Model::preset(Kind::Polynomial(1));
    let fit = Problem {
        model: &line,
        x: &tx,
        y: &ty,
        xerr: txerr.as_deref(),
        yerr: tyerr.as_deref(),
        guess: vec![1.0, 0.0],
        guessed: vec![false, false],
        max_iterations,
        tolerance,
    }
    .solve()?;

    // line parameters (slope B, intercept A) -> (a, b)
    let (slope, intercept) = (fit.params[0], fit.params[1]);
    let a = sign * intercept.exp();
    let params = vec![a, slope];
    // J = ∂(a, b)/∂(B, A) = [[0, a], [1, 0]], covariance J C Jᵀ
    let c = &fit.covariance;
    let covariance = vec![
        vec![a * a * c[1][1], a * c[1][0]],
        vec![a * c[0][1], c[0][0]],
    ];
    let mut vals = model.workspace();
    let fitted = x.iter().map(|&v| model.eval(v, &params, &mut vals)).collect();
    Ok(Fit {
        params,
        covariance,
        chi2: fit.chi2,
        converged: fit.converged,
        evaluations: fit.evaluations,
        method: format!("{name} ({})", fit.method),
        weighted: fit.weighted,
        fitted,
    })
}
