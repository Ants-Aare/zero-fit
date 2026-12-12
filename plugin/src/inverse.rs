use crate::model::Model;

pub fn numeric(model: &Model, p: &[f64], target: f64, domain: (f64, f64), data: (&[f64], &[f64])) -> f64 {
    let mut vals = model.workspace();
    let mut g = |x: f64| model.eval(x, p, &mut vals) - target;
    let samples = 400;
    let (lo, hi) = domain;
    let xs: Vec<f64> = (0..samples).map(|i| lo + (hi - lo) * i as f64 / (samples - 1) as f64).collect();
    let gs: Vec<f64> = xs.iter().map(|&x| g(x)).collect();
    let mut roots = Vec::new();
    for i in 0..samples - 1 {
        let (ga, gb) = (gs[i], gs[i + 1]);
        if !ga.is_finite() || !gb.is_finite() {
            continue;
        }
        if ga == 0.0 {
            roots.push(xs[i]);
        } else if ga * gb < 0.0 {
            let (mut a, mut b, mut fa) = (xs[i], xs[i + 1], ga);
            for _ in 0..200 {
                let m = 0.5 * (a + b);
                if m == a || m == b {
                    break;
                }
                let fm = g(m);
                if fm == 0.0 || !fm.is_finite() {
                    a = m;
                    b = m;
                    break;
                }
                if (fa < 0.0) == (fm < 0.0) {
                    a = m;
                    fa = fm;
                } else {
                    b = m;
                }
            }
            roots.push(0.5 * (a + b));
        }
    }
    if gs[samples - 1] == 0.0 {
        roots.push(xs[samples - 1]);
    }
    let (data_x, data_y) = data;
    let anchor = data_x
        .iter()
        .zip(data_y)
        .min_by(|a, b| (a.1 - target).abs().total_cmp(&(b.1 - target).abs()))
        .map_or(0.5 * (lo + hi), |(x, _)| *x);
    roots
        .into_iter()
        .min_by(|a, b| (a - anchor).abs().total_cmp(&(b - anchor).abs()))
        .unwrap_or(f64::NAN)
}

pub fn default_domain(x: &[f64]) -> (f64, f64) {
    let lo = x.iter().cloned().fold(f64::INFINITY, f64::min);
    let hi = x.iter().cloned().fold(f64::NEG_INFINITY, f64::max);
    let width = if hi > lo { hi - lo } else { lo.abs().max(1.0) };
    (lo - width / 2.0, hi + width / 2.0)
}
