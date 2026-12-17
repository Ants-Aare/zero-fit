//! zero-fit wasm plugin: fits the built-in models (presets) and
//! user-defined models (expression trees from Typst), evaluates them and
//! solves them for x. Input and output are CBOR maps.

pub mod diff;
pub mod expr;
pub mod hypothesis;
pub mod integrate;
pub mod inverse;
pub mod linearise;
pub mod model;
pub mod propagate;
pub mod solver;
pub mod stats;

use ciborium::Value;
use expr::as_f64;
use model::{field, Kind, Model};
use solver::{Fit, Problem};

#[cfg(target_arch = "wasm32")]
use wasm_minimal_protocol::*;

#[cfg(target_arch = "wasm32")]
initiate_protocol!();

fn decode(input: &[u8]) -> Result<Vec<(Value, Value)>, String> {
    match ciborium::from_reader(input).map_err(|e| format!("could not decode input: {e}"))? {
        Value::Map(m) => Ok(m),
        _ => Err("input must be a map".into()),
    }
}

fn encode(pairs: Vec<(&str, Value)>) -> Result<Vec<u8>, String> {
    let map = Value::Map(pairs.into_iter().map(|(k, v)| (Value::Text(k.into()), v)).collect());
    let mut out = Vec::new();
    ciborium::into_writer(&map, &mut out).map_err(|e| e.to_string())?;
    Ok(out)
}

fn floats(value: Option<&Value>, name: &str) -> Result<Option<Vec<f64>>, String> {
    match value {
        None => Ok(None),
        Some(Value::Array(items)) => items
            .iter()
            .map(|v| as_f64(v).ok_or_else(|| format!("`{name}` must only contain numbers")))
            .collect::<Result<Vec<_>, _>>()
            .map(Some),
        Some(_) => Err(format!("`{name}` must be an array")),
    }
}

fn required(map: &[(Value, Value)], name: &str) -> Result<Vec<f64>, String> {
    floats(field(map, name), name)?.ok_or_else(|| format!("missing `{name}`"))
}

fn model(map: &[(Value, Value)]) -> Result<Model, String> {
    Model::from_value(field(map, "model").ok_or("missing `model`")?)
}

fn num(v: f64) -> Value {
    if v.is_finite() { Value::Float(v) } else { Value::Null }
}

fn nums(v: &[f64]) -> Value {
    Value::Array(v.iter().map(|&x| num(x)).collect())
}

#[cfg_attr(target_arch = "wasm32", wasm_func)]
pub fn fit(input: &[u8]) -> Result<Vec<u8>, String> {
    let fit = run_fit(&decode(input)?)?;
    encode(vec![
        ("params", nums(&fit.params)),
        ("covariance", Value::Array(fit.covariance.iter().map(|row| nums(row)).collect())),
        ("chi-squared", num(fit.chi2)),
        ("converged", Value::Bool(fit.converged)),
        ("evaluations", Value::Integer((fit.evaluations as u64).into())),
        ("method", Value::Text(fit.method.clone())),
        ("weighted", Value::Bool(fit.weighted)),
        ("fitted", nums(&fit.fitted)),
    ])
}

pub fn run_fit(map: &[(Value, Value)]) -> Result<Fit, String> {
    let model = model(map)?;
    if !model.tape.uses_x() {
        return Err("the model does not depend on the independent variable".into());
    }
    let m = model.n_params();
    let x = required(map, "x")?;
    let y = required(map, "y")?;
    let mut xerr = floats(field(map, "xerr"), "xerr")?;
    let mut yerr = floats(field(map, "yerr"), "yerr")?;
    if x.len() != y.len()
        || xerr.as_ref().is_some_and(|e| e.len() != x.len())
        || yerr.as_ref().is_some_and(|e| e.len() != x.len())
    {
        return Err("zero-fit: x, y and their uncertainties must have the same length".into());
    }
    if x.len() <= m {
        return Err(format!("zero-fit: need more data points ({}) than parameters ({m})", x.len()));
    }
    model.check(&x)?;
    let max_iterations = field(map, "max-iterations").and_then(as_f64).unwrap_or(200.0) as usize;
    let tolerance = field(map, "tolerance").and_then(as_f64).unwrap_or(1e-12);

    // an explicit method decides which uncertainties are used
    let method = match field(map, "method") {
        None => None,
        Some(Value::Text(t)) if t == "auto" => None,
        Some(Value::Text(t)) => Some(t.as_str()),
        Some(_) => return Err("`method` must be a string".into()),
    };
    match method {
        None => {}
        Some("ordinary") => {
            xerr = None;
            yerr = None;
        }
        Some("weighted") => {
            if yerr.is_none() {
                return Err("zero-fit: the method \"weighted\" needs uncertainties in y (`yerr` or values like \"1.2+-0.1\").".into());
            }
            xerr = None;
        }
        Some("effective-variance") => {
            if xerr.is_none() {
                return Err("zero-fit: the method \"effective-variance\" needs uncertainties in x (`xerr` or values like \"1.2+-0.1\").".into());
            }
        }
        Some(linear @ ("log-linear" | "log-log")) => {
            let fits = matches!(
                (linear, model.kind),
                ("log-linear", Kind::Exponential) | ("log-log", Kind::Power)
            );
            if !fits {
                return Err(format!("zero-fit: the method \"{linear}\" is not available for this model."));
            }
            return linearise::fit(&model, &x, &y, xerr.as_deref(), yerr.as_deref(), max_iterations, tolerance);
        }
        Some(other) => return Err(format!("zero-fit: unknown method \"{other}\".")),
    }
    let (guess, guessed): (Vec<f64>, Vec<bool>) = match field(map, "guess") {
        Some(Value::Array(items)) if items.len() == m => items
            .iter()
            .map(|v| as_f64(v).map_or((1.0, false), |g| (g, true)))
            .unzip(),
        Some(_) => return Err("`guess` must have one entry per parameter".into()),
        None => (vec![1.0; m], vec![false; m]),
    };
    Problem {
        model: &model,
        x: &x,
        y: &y,
        xerr: xerr.as_deref(),
        yerr: yerr.as_deref(),
        guess,
        guessed,
        max_iterations,
        tolerance,
    }
    .solve()
}

#[cfg_attr(target_arch = "wasm32", wasm_func)]
pub fn evaluate(input: &[u8]) -> Result<Vec<u8>, String> {
    let map = decode(input)?;
    encode(vec![("y", nums(&run_evaluate(&map)?))])
}

pub fn run_evaluate(map: &[(Value, Value)]) -> Result<Vec<f64>, String> {
    let model = model(map)?;
    let p = required(map, "params")?;
    let mut vals = model.workspace();
    Ok(required(map, "x")?.iter().map(|&x| model.eval(x, &p, &mut vals)).collect())
}

#[cfg_attr(target_arch = "wasm32", wasm_func)]
pub fn invert(input: &[u8]) -> Result<Vec<u8>, String> {
    let map = decode(input)?;
    encode(vec![("x", nums(&run_invert(&map)?))])
}

pub fn run_invert(map: &[(Value, Value)]) -> Result<Vec<f64>, String> {
    let model = model(map)?;
    let p = required(map, "params")?;
    let data_x = required(map, "data-x")?;
    let data_y = required(map, "data-y")?;
    let domain = match floats(field(map, "domain"), "domain")? {
        Some(d) if d.len() == 2 => (d[0], d[1]),
        Some(_) => return Err("`domain` must have two entries".into()),
        None => inverse::default_domain(&data_x),
    };
    Ok(required(map, "y")?
        .iter()
        .map(|&target| {
            model
                .inverse(&p, target)
                .unwrap_or_else(|| inverse::numeric(&model, &p, target, domain, (&data_x, &data_y)))
        })
        .collect())
}

/// An array of numbers in which `none` stands for a non-finite value.
fn floats_or_nan(value: Option<&Value>, name: &str) -> Result<Option<Vec<f64>>, String> {
    match value {
        None => Ok(None),
        Some(Value::Array(items)) => items
            .iter()
            .map(|v| if v.is_null() { Ok(f64::NAN) } else { as_f64(v).ok_or_else(|| format!("`{name}` must only contain numbers")) })
            .collect::<Result<Vec<_>, _>>()
            .map(Some),
        Some(_) => Err(format!("`{name}` must be an array")),
    }
}

fn number(map: &[(Value, Value)], name: &str) -> Result<f64, String> {
    field(map, name).and_then(as_f64).ok_or_else(|| format!("missing number `{name}`"))
}

fn text<'a>(map: &'a [(Value, Value)], name: &str) -> Result<&'a str, String> {
    match field(map, name) {
        Some(Value::Text(t)) => Ok(t),
        _ => Err(format!("missing text `{name}`")),
    }
}

fn flag(map: &[(Value, Value)], name: &str) -> bool {
    matches!(field(map, name), Some(Value::Bool(true)))
}

fn opt(v: Option<f64>) -> Value {
    v.map(num).unwrap_or(Value::Null)
}

/// A function of Student's t, F or the normal distribution: `(fn: "t-quantile", args: (0.975, 4))`.
#[cfg_attr(target_arch = "wasm32", wasm_func)]
pub fn distribution(input: &[u8]) -> Result<Vec<u8>, String> {
    let map = decode(input)?;
    let a = required(&map, "args")?;
    let arg = |i: usize| a.get(i).copied().ok_or_else(|| "too few `args`".to_string());
    let value = match text(&map, "fn")? {
        "t-cdf" => stats::t_cdf(arg(0)?, arg(1)?),
        "t-quantile" => stats::t_quantile(arg(0)?, arg(1)?),
        "f-cdf" => stats::f_cdf(arg(0)?, arg(1)?, arg(2)?),
        "f-quantile" => stats::f_quantile(arg(0)?, arg(1)?, arg(2)?),
        "normal-quantile" => stats::normal_quantile(arg(0)?),
        other => return Err(format!("unknown distribution function `{other}`")),
    };
    encode(vec![("value", num(value))])
}

/// A hypothesis or outlier test (`test`: "t", "f", "anova", "grubbs" or "dixon"). Problems with
/// the data come back as `error` for Typst to report.
#[cfg_attr(target_arch = "wasm32", wasm_func)]
pub fn hypothesis(input: &[u8]) -> Result<Vec<u8>, String> {
    let map = decode(input)?;
    match run_hypothesis(&map) {
        Ok(pairs) => encode(pairs),
        Err(error) => encode(vec![("error", Value::Text(error))]),
    }
}

pub fn run_hypothesis(map: &[(Value, Value)]) -> Result<Vec<(&'static str, Value)>, String> {
    use hypothesis::Alternative;
    let level = number(map, "level")?;
    let alternative = || text(map, "alternative").and_then(Alternative::parse);
    let interval = |(lo, hi): (Option<f64>, Option<f64>)| Value::Array(vec![opt(lo), opt(hi)]);
    Ok(match text(map, "test")? {
        "t" => {
            let x = required(map, "x")?;
            let y = floats(field(map, "y"), "y")?;
            let r = hypothesis::t_test(&x, y.as_deref(), number(map, "mu")?, flag(map, "paired"), flag(map, "equal-variance"), alternative()?, level)?;
            vec![
                ("method", Value::Text(r.method.into())),
                ("statistic", num(r.statistic)),
                ("dof", num(r.dof)),
                ("p", num(r.p)),
                ("estimate", num(r.estimate)),
                ("se", num(r.se)),
                ("interval", interval(r.interval)),
                ("means", nums(&r.means)),
            ]
        }
        "f" => {
            let (ratio, d1, d2, p, bounds) = hypothesis::f_test(&required(map, "x")?, &required(map, "y")?, alternative()?, level)?;
            vec![("statistic", num(ratio)), ("dof", nums(&[d1, d2])), ("p", num(p)), ("interval", interval(bounds))]
        }
        "anova" => {
            let groups = match field(map, "groups") {
                Some(Value::Array(items)) => items
                    .iter()
                    .map(|g| floats(Some(g), "groups")?.ok_or_else(|| "empty group".to_string()))
                    .collect::<Result<Vec<_>, _>>()?,
                _ => return Err("missing `groups`".into()),
            };
            let r = hypothesis::anova(&groups)?;
            vec![
                ("statistic", num(r.statistic)),
                ("dof", nums(&[r.dof.0, r.dof.1])),
                ("p", num(r.p)),
                ("ss-between", num(r.ss_between)),
                ("ss-within", num(r.ss_within)),
                ("means", nums(&r.means)),
            ]
        }
        "grubbs" => {
            let (index, statistic, critical, p) = hypothesis::grubbs(&required(map, "x")?, alternative()?, level)?;
            vec![("index", Value::Integer((index as u64).into())), ("statistic", num(statistic)), ("critical", num(critical)), ("p", num(p))]
        }
        "dixon" => {
            let (index, statistic, critical) = hypothesis::dixon(&required(map, "x")?, level)?;
            vec![("index", Value::Integer((index as u64).into())), ("statistic", num(statistic)), ("critical", num(critical))]
        }
        other => return Err(format!("unknown test `{other}`")),
    })
}

/// The fitted curve at `x` with its variance from the covariance of the parameters, the slopes
/// and, with `measurement: true`, the variance of a new measurement.
#[cfg_attr(target_arch = "wasm32", wasm_func)]
pub fn propagate(input: &[u8]) -> Result<Vec<u8>, String> {
    let map = decode(input)?;
    let model = model(&map)?;
    let p = required(&map, "params")?;
    let xs = floats_or_nan(field(&map, "x"), "x")?.ok_or("missing `x`")?;
    let mut vals = model.workspace();
    let y: Vec<f64> = xs.iter().map(|&x| model.eval(x, &p, &mut vals)).collect();
    let covariance = match field(&map, "covariance") {
        Some(Value::Array(rows)) => Some(
            rows.iter()
                .map(|r| floats_or_nan(Some(r), "covariance").map(|r| r.unwrap_or_default()))
                .collect::<Result<Vec<_>, _>>()?,
        ),
        _ => None,
    };
    let curve = covariance.map(|c| propagate::curve_variance(&model, &p, &c, &xs));
    let range = required(&map, "x-range")?;
    let width = if range.len() == 2 && range[1] > range[0] { range[1] - range[0] } else { 1.0 };
    let slopes = propagate::slopes(&model, &p, &xs, width);
    let mut out = vec![
        ("y", nums(&y)),
        ("curve", curve.as_deref().map(nums).unwrap_or(Value::Null)),
        ("slope", nums(&slopes)),
    ];
    if flag(&map, "measurement") {
        let yerr = floats(field(&map, "yerr"), "yerr")?;
        let xerr = floats(field(&map, "xerr"), "xerr")?;
        let residuals = floats_or_nan(field(&map, "residuals"), "residuals")?.unwrap_or_default();
        let variance = propagate::measurement_variance(
            &xs,
            &slopes,
            &required(&map, "data-x")?,
            yerr.as_deref(),
            xerr.as_deref(),
            &residuals,
            p.len(),
        );
        out.push(("measurement", nums(&variance)));
    }
    encode(out)
}

/// The derivative of an expression (`expr`, in the format of custom models) with respect to x,
/// simplified, in the same format.
#[cfg_attr(target_arch = "wasm32", wasm_func)]
pub fn differentiate(input: &[u8]) -> Result<Vec<u8>, String> {
    let map = decode(input)?;
    let expr = diff::read(field(&map, "expr").ok_or("missing `expr`")?)?;
    encode(vec![("expr", diff::write(&diff::differentiate(&expr)))])
}

/// ∫ f(x) dx from `from` to `to` for the model with `params`, with ∫ ∂f/∂p dx (`gradient`) for its
/// uncertainty and f at both bounds (for uncertain bounds).
#[cfg_attr(target_arch = "wasm32", wasm_func)]
pub fn integrate(input: &[u8]) -> Result<Vec<u8>, String> {
    let map = decode(input)?;
    let model = model(&map)?;
    let p = required(&map, "params")?;
    let (a, b) = (number(&map, "from")?, number(&map, "to")?);
    let r = integrate::integrate(&model, &p, a, b)?;
    let mut vals = model.workspace();
    encode(vec![
        ("value", num(r.value)),
        ("gradient", nums(&r.gradient)),
        ("error", num(r.error)),
        ("converged", Value::Bool(r.converged)),
        ("f-from", num(model.eval(a, &p, &mut vals))),
        ("f-to", num(model.eval(b, &p, &mut vals))),
    ])
}

#[cfg(test)]
mod tests {
    use super::*;

    fn t(s: &str) -> Value {
        Value::Text(s.into())
    }
    fn arr(v: &[f64]) -> Value {
        Value::Array(v.iter().map(|&f| Value::Float(f)).collect())
    }
    fn node(items: Vec<Value>) -> Value {
        Value::Array(items)
    }
    fn p(i: u64) -> Value {
        node(vec![t("p"), Value::Integer(i.into())])
    }
    fn x() -> Value {
        node(vec![t("x")])
    }
    fn op(name: &str, args: Vec<Value>) -> Value {
        let mut v = vec![t(name)];
        v.extend(args);
        node(v)
    }
    fn preset(name: &str, degree: Option<u64>) -> Value {
        let mut m = vec![(t("preset"), t(name))];
        if let Some(d) = degree {
            m.push((t("degree"), Value::Integer(d.into())));
        }
        Value::Map(m)
    }
    fn custom(expr: Value, params: u64) -> Value {
        Value::Map(vec![(t("expr"), expr), (t("params"), Value::Integer(params.into()))])
    }
    fn input(model: Value, pairs: Vec<(&str, Value)>) -> Vec<(Value, Value)> {
        let mut m = vec![(t("model"), model)];
        m.extend(pairs.into_iter().map(|(k, v)| (t(k), v)));
        m
    }

    #[test]
    fn polynomial_preset_is_exact() {
        let xs: Vec<f64> = (0..8).map(|i| i as f64 - 3.0).collect();
        let ys: Vec<f64> = xs.iter().map(|x| 0.5 * x * x * x - x + 2.0).collect();
        let fit = run_fit(&input(preset("polynomial", Some(3)), vec![("x", arr(&xs)), ("y", arr(&ys))])).unwrap();
        for (got, want) in fit.params.iter().zip([0.5, 0.0, -1.0, 2.0]) {
            assert!((got - want).abs() < 1e-10, "{:?}", fit.params);
        }
        assert_eq!(fit.method, "ordinary least squares");
    }

    #[test]
    fn exponential_and_power_presets() {
        let xs = [0.5, 1.0, 2.0, 3.0, 4.0, 6.0];
        let e: Vec<f64> = xs.iter().map(|x: &f64| -2.0 * (0.3 * x).exp()).collect();
        let fit = run_fit(&input(preset("exponential", None), vec![("x", arr(&xs)), ("y", arr(&e))])).unwrap();
        assert!((fit.params[0] + 2.0).abs() < 1e-9 && (fit.params[1] - 0.3).abs() < 1e-9);
        let pw: Vec<f64> = xs.iter().map(|x: &f64| 3.0 * x.powf(-0.5)).collect();
        let fit = run_fit(&input(preset("power", None), vec![("x", arr(&xs)), ("y", arr(&pw))])).unwrap();
        assert!((fit.params[0] - 3.0).abs() < 1e-9 && (fit.params[1] + 0.5).abs() < 1e-9);
    }

    #[test]
    fn preset_checks() {
        let err = run_fit(&input(preset("logarithmic", None), vec![("x", arr(&[0.0, 1.0, 2.0])), ("y", arr(&[1.0, 2.0, 3.0]))]));
        assert!(err.unwrap_err().contains("positive"));
        let err = run_fit(&input(preset("polynomial", Some(2)), vec![("x", arr(&[1.0, 1.0, 2.0, 2.0])), ("y", arr(&[1.0, 2.0, 3.0, 4.0]))]));
        assert!(err.unwrap_err().contains("distinct x values"));
    }

    #[test]
    fn michaelis_menten_from_default_guess() {
        let s = [0.1, 0.25, 0.5, 1.0, 2.0, 4.0, 8.0, 16.0];
        let v: Vec<f64> = s.iter().map(|s| 120.0 * s / (1.3 + s)).collect();
        let e = op("div", vec![op("mul", vec![p(0), x()]), op("add", vec![p(1), x()])]);
        let fit = run_fit(&input(custom(e, 2), vec![("x", arr(&s)), ("y", arr(&v))])).unwrap();
        assert!((fit.params[0] - 120.0).abs() < 1e-6 && (fit.params[1] - 1.3).abs() < 1e-8, "{:?}", fit.params);
        assert!((fit.fitted[3] - v[3]).abs() < 1e-8);
    }

    #[test]
    fn weighted_covariance_is_absolute() {
        let e = op("mul", vec![p(0), x()]);
        let fit = run_fit(&input(
            custom(e, 1),
            vec![("x", arr(&[1.0, 2.0, 3.0])), ("y", arr(&[1.1, 1.9, 3.2])), ("yerr", arr(&[1.0; 3]))],
        ))
        .unwrap();
        assert!((fit.covariance[0][0] - 1.0 / 14.0).abs() < 1e-12);
        assert_eq!(fit.method, "weighted least squares");
    }

    #[test]
    fn log_linear_matches_line_through_logs() {
        let xs = [0.0, 1.0, 2.0, 3.0, 4.0, 5.0];
        let ys = [3.1, 1.9, 1.1, 0.72, 0.4, 0.26];
        let fit = run_fit(&input(
            preset("exponential", None),
            vec![("x", arr(&xs)), ("y", arr(&ys)), ("method", t("log-linear"))],
        ))
        .unwrap();
        // closed-form least squares of ln y against x
        let ln: Vec<f64> = ys.iter().map(|v: &f64| v.ln()).collect();
        let n = xs.len() as f64;
        let (mx, my) = (xs.iter().sum::<f64>() / n, ln.iter().sum::<f64>() / n);
        let sxx: f64 = xs.iter().map(|x| (x - mx).powi(2)).sum();
        let sxy: f64 = xs.iter().zip(&ln).map(|(x, y)| (x - mx) * (y - my)).sum();
        let b = sxy / sxx;
        assert!((fit.params[1] - b).abs() < 1e-12);
        assert!((fit.params[0] - (my - b * mx).exp()).abs() < 1e-12);
        assert_eq!(fit.method, "log-linear (ordinary least squares)");
    }

    #[test]
    fn explicit_methods() {
        let xs = [1.0, 2.0, 3.0, 4.0];
        let ys = [2.1, 3.9, 6.2, 7.8];
        let errs = arr(&[0.1, 0.2, 0.1, 0.3]);
        let base = |method: &str, extra: Vec<(&'static str, Value)>| {
            let mut pairs = vec![("x", arr(&xs)), ("y", arr(&ys)), ("method", t(method))];
            pairs.extend(extra);
            run_fit(&input(preset("polynomial", Some(1)), pairs))
        };
        let fit = base("ordinary", vec![("yerr", errs.clone()), ("xerr", errs.clone())]).unwrap();
        assert_eq!(fit.method, "ordinary least squares");
        assert!(!fit.weighted);
        let fit = base("weighted", vec![("yerr", errs.clone()), ("xerr", errs.clone())]).unwrap();
        assert_eq!(fit.method, "weighted least squares");
        assert!(base("weighted", vec![]).unwrap_err().contains("needs uncertainties in y"));
        assert!(base("effective-variance", vec![("yerr", errs)]).unwrap_err().contains("in x"));
        assert!(base("log-linear", vec![]).unwrap_err().contains("not available"));
        assert!(base("cubic", vec![]).unwrap_err().contains("unknown method"));
    }

    #[test]
    fn evaluate_and_invert() {
        let params = arr(&[2.0, 1.0]);
        let y = run_evaluate(&input(preset("polynomial", Some(1)), vec![("params", params.clone()), ("x", arr(&[0.0, 3.0]))])).unwrap();
        assert_eq!(y, vec![1.0, 7.0]);
        let data = vec![("data-x", arr(&[0.0, 5.0])), ("data-y", arr(&[1.0, 11.0]))];
        let mut pairs = vec![("params", params), ("y", arr(&[7.0]))];
        pairs.extend(data.clone());
        assert_eq!(run_invert(&input(preset("polynomial", Some(1)), pairs)).unwrap(), vec![3.0]);
        // numeric: x² = 4 near the data at x = 2 → 2, not -2
        let sq = custom(op("mul", vec![p(0), op("pow", vec![x(), node(vec![t("num"), Value::Float(2.0)])])]), 1);
        let pairs = vec![("params", arr(&[1.0])), ("y", arr(&[4.0, -1.0])), ("data-x", arr(&[1.0, 2.0, 3.0])), ("data-y", arr(&[1.0, 4.0, 9.0]))];
        let xs = run_invert(&input(sq, pairs)).unwrap();
        assert!((xs[0] - 2.0).abs() < 1e-12 && xs[1].is_nan());
    }

    #[test]
    fn propagate_linear() {
        // y = a x + b: Var = x² C_aa + 2 x C_ab + C_bb, slope a
        let cov = Value::Array(vec![arr(&[0.04, -0.01]), arr(&[-0.01, 0.09])]);
        let pairs = vec![
            ("params", arr(&[2.0, 1.0])),
            ("covariance", cov),
            ("x", arr(&[0.0, 1.5, 3.0])),
            ("x-range", arr(&[0.0, 2.0])),
            ("measurement", Value::Bool(true)),
            ("data-x", arr(&[0.0, 1.0, 2.0])),
            ("yerr", arr(&[0.1, 0.2, 0.4])),
        ];
        let out = propagate(&{
            let mut b = Vec::new();
            ciborium::into_writer(&Value::Map(input(preset("polynomial", Some(1)), pairs)), &mut b).unwrap();
            b
        })
        .unwrap();
        let out = decode(&out).unwrap();
        let get = |k: &str| floats(field(&out, k), k).unwrap().unwrap();
        assert_eq!(get("y"), vec![1.0, 4.0, 7.0]);
        for (x, v) in [0.0, 1.5, 3.0].iter().zip(get("curve")) {
            let want = x * x * 0.04 - 2.0 * x * 0.01 + 0.09;
            assert!((v - want).abs() < 1e-12, "{v} {want}");
        }
        assert!(get("slope").iter().all(|s| (s - 2.0).abs() < 1e-9));
        // yerr interpolated: 0.3 at x = 1.5, the last value beyond the data
        let m = get("measurement");
        assert!((m[1] - 0.09).abs() < 1e-12 && (m[2] - 0.16).abs() < 1e-12);
    }

    #[test]
    fn hypothesis_errors_are_values() {
        let map = vec![(t("test"), t("t")), (t("x"), arr(&[1.0])), (t("level"), Value::Float(0.95)), (t("mu"), Value::Float(0.0)), (t("alternative"), t("two-sided"))];
        let err = run_hypothesis(&map).unwrap_err();
        assert!(err.contains("at least 2 values"));
    }
}
