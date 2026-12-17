//! Hypothesis and outlier tests: the numbers behind `zfit.test`. Typst reads the values, converts
//! units and builds the quantities; errors about the data come back as `error`.

use crate::stats::{f_cdf, f_quantile, t_cdf, t_quantile};

fn mean(v: &[f64]) -> f64 {
    v.iter().sum::<f64>() / v.len() as f64
}

/// The sample variance (n - 1).
pub fn variance(v: &[f64]) -> f64 {
    let m = mean(v);
    v.iter().map(|x| (x - m) * (x - m)).sum::<f64>() / (v.len() as f64 - 1.0)
}

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Alternative {
    TwoSided,
    Less,
    Greater,
}

impl Alternative {
    pub fn parse(name: &str) -> Result<Self, String> {
        match name {
            "two-sided" => Ok(Self::TwoSided),
            "less" => Ok(Self::Less),
            "greater" => Ok(Self::Greater),
            _ => Err(format!("unknown alternative `{name}`")),
        }
    }
}

#[derive(Debug, PartialEq)]
pub struct TTest {
    pub method: &'static str,
    pub statistic: f64,
    pub dof: f64,
    pub p: f64,
    pub estimate: f64,
    pub se: f64,
    pub interval: (Option<f64>, Option<f64>),
    pub means: Vec<f64>,
}

/// Student's t: one sample against `mu`, two samples (Welch, or pooled with `equal_variance`) or paired.
pub fn t_test(
    x: &[f64],
    y: Option<&[f64]>,
    mu: f64,
    paired: bool,
    equal_variance: bool,
    alternative: Alternative,
    level: f64,
) -> Result<TTest, String> {
    let one = |v: &[f64], method| {
        if v.len() < 2 {
            return Err(format!("a t-test needs at least 2 values, got {}", v.len()));
        }
        Ok((method, mean(v), (variance(v) / v.len() as f64).sqrt(), v.len() as f64 - 1.0, vec![]))
    };
    let (method, estimate, se, dof, means) = match y {
        None => one(x, "one-sample")?,
        Some(y) if paired => {
            if x.len() != y.len() {
                return Err(format!("`x` and `y` must have the same length, got {} and {}", x.len(), y.len()));
            }
            let d: Vec<f64> = x.iter().zip(y).map(|(a, b)| a - b).collect();
            one(&d, "paired")?
        }
        Some(y) => {
            for v in [x, y] {
                if v.len() < 2 {
                    return Err(format!("a t-test needs at least 2 values, got {}", v.len()));
                }
            }
            let (na, nb) = (x.len() as f64, y.len() as f64);
            let (va, vb) = (variance(x), variance(y));
            let means = vec![mean(x), mean(y)];
            let estimate = means[0] - means[1];
            if equal_variance {
                let pooled = ((na - 1.0) * va + (nb - 1.0) * vb) / (na + nb - 2.0);
                ("student", estimate, (pooled * (1.0 / na + 1.0 / nb)).sqrt(), na + nb - 2.0, means)
            } else {
                let (wa, wb) = (va / na, vb / nb);
                let dof = (wa + wb).powi(2) / (wa * wa / (na - 1.0) + wb * wb / (nb - 1.0));
                ("welch", estimate, (wa + wb).sqrt(), dof, means)
            }
        }
    };
    if !(se > 0.0) {
        return Err("the values don't vary, a t-test is not possible.".into());
    }
    let statistic = (estimate - mu) / se;
    let alpha = 1.0 - level;
    let (p, interval) = match alternative {
        Alternative::TwoSided => {
            let h = t_quantile(1.0 - alpha / 2.0, dof) * se;
            (2.0 * (1.0 - t_cdf(statistic.abs(), dof)), (Some(estimate - h), Some(estimate + h)))
        }
        Alternative::Less => (t_cdf(statistic, dof), (None, Some(estimate + t_quantile(1.0 - alpha, dof) * se))),
        Alternative::Greater => (1.0 - t_cdf(statistic, dof), (Some(estimate - t_quantile(1.0 - alpha, dof) * se), None)),
    };
    Ok(TTest { method, statistic, dof, p, estimate, se, interval, means })
}

/// The variance ratio s_x² / s_y² with its p-value and confidence interval.
pub fn f_test(x: &[f64], y: &[f64], alternative: Alternative, level: f64) -> Result<(f64, f64, f64, f64, (Option<f64>, Option<f64>)), String> {
    for v in [x, y] {
        if v.len() < 2 {
            return Err(format!("an F-test needs at least 2 values, got {}", v.len()));
        }
    }
    let (vx, vy) = (variance(x), variance(y));
    if !(vx > 0.0 && vy > 0.0) {
        return Err("the values don't vary, an F-test is not possible.".into());
    }
    let (d1, d2) = (x.len() as f64 - 1.0, y.len() as f64 - 1.0);
    let ratio = vx / vy;
    let cdf = f_cdf(ratio, d1, d2);
    let alpha = 1.0 - level;
    let (p, interval) = match alternative {
        Alternative::TwoSided => (
            (2.0 * cdf.min(1.0 - cdf)).min(1.0),
            (Some(ratio / f_quantile(1.0 - alpha / 2.0, d1, d2)), Some(ratio / f_quantile(alpha / 2.0, d1, d2))),
        ),
        Alternative::Less => (cdf, (None, Some(ratio / f_quantile(alpha, d1, d2)))),
        Alternative::Greater => (1.0 - cdf, (Some(ratio / f_quantile(1.0 - alpha, d1, d2)), None)),
    };
    Ok((ratio, d1, d2, p, interval))
}

#[derive(Debug)]
pub struct Anova {
    pub statistic: f64,
    pub dof: (f64, f64),
    pub p: f64,
    pub ss_between: f64,
    pub ss_within: f64,
    pub means: Vec<f64>,
}

/// One-way analysis of variance.
pub fn anova(groups: &[Vec<f64>]) -> Result<Anova, String> {
    if groups.len() < 2 {
        return Err(format!("anova needs at least two groups, got {}", groups.len()));
    }
    let n: usize = groups.iter().map(|g| g.len()).sum();
    let k = groups.len();
    if n <= k || groups.iter().any(|g| g.is_empty()) {
        return Err("anova needs more values than groups.".into());
    }
    let grand = groups.iter().flatten().sum::<f64>() / n as f64;
    let means: Vec<f64> = groups.iter().map(|g| mean(g)).collect();
    let ss_between: f64 = groups.iter().zip(&means).map(|(g, m)| g.len() as f64 * (m - grand).powi(2)).sum();
    let ss_within: f64 = groups.iter().zip(&means).map(|(g, m)| g.iter().map(|v| (v - m).powi(2)).sum::<f64>()).sum();
    if !(ss_within > 0.0) {
        return Err("the values within the groups don't vary, an ANOVA is not possible.".into());
    }
    let (d1, d2) = ((k - 1) as f64, (n - k) as f64);
    let statistic = (ss_between / d1) / (ss_within / d2);
    Ok(Anova { statistic, dof: (d1, d2), p: 1.0 - f_cdf(statistic, d1, d2), ss_between, ss_within, means })
}

/// Grubbs's test: (index, G, G_crit, p).
pub fn grubbs(v: &[f64], alternative: Alternative, level: f64) -> Result<(usize, f64, f64, f64), String> {
    let n = v.len();
    if n < 3 {
        return Err(format!("Grubbs's test needs at least 3 values, got {n}"));
    }
    let m = mean(v);
    let s = variance(v).sqrt();
    if !(s > 0.0) {
        return Err("the values don't vary, Grubbs's test is not possible.".into());
    }
    let key = |i: &usize| match alternative {
        Alternative::Greater => v[*i],
        Alternative::Less => -v[*i],
        Alternative::TwoSided => (v[*i] - m).abs(),
    };
    // the first of equal candidates, like a stable sort
    let mut index = 0;
    for i in 1..n {
        if key(&i) > key(&index) {
            index = i;
        }
    }
    let statistic = (v[index] - m).abs() / s;
    let nf = n as f64;
    let tails = if alternative == Alternative::TwoSided { 2.0 * nf } else { nf };
    let tc = t_quantile(1.0 - (1.0 - level) / tails, nf - 2.0);
    let critical = (nf - 1.0) / nf.sqrt() * (tc * tc / (nf - 2.0 + tc * tc)).sqrt();
    let denominator = (nf - 1.0).powi(2) - nf * statistic * statistic;
    let p = if denominator <= 0.0 {
        0.0
    } else {
        let tg = (nf * (nf - 2.0) * statistic * statistic / denominator).sqrt();
        (tails * (1.0 - t_cdf(tg, nf - 2.0))).min(1.0)
    };
    Ok((index, statistic, critical, p))
}

/// Critical values of Dixon's Q (r10, two-sided) for n = 3 … 10 (Rorabacher 1991).
const DIXON: [(f64, [f64; 8]); 3] = [
    (0.90, [0.941, 0.765, 0.642, 0.560, 0.507, 0.468, 0.437, 0.412]),
    (0.95, [0.970, 0.829, 0.710, 0.625, 0.568, 0.526, 0.493, 0.466]),
    (0.99, [0.994, 0.926, 0.821, 0.740, 0.680, 0.634, 0.598, 0.568]),
];

/// Dixon's Q test: (index, Q, Q_crit).
pub fn dixon(v: &[f64], level: f64) -> Result<(usize, f64, f64), String> {
    let table = DIXON
        .iter()
        .find(|(l, _)| (l - level).abs() < 1e-9)
        .ok_or_else(|| format!("Dixon's Q test has critical values for 90%, 95% and 99%, got {}%", level * 100.0))?;
    let n = v.len();
    if !(3..=10).contains(&n) {
        return Err(format!("Dixon's Q test is for 3 to 10 values, got {n}. Use Grubbs's test for more."));
    }
    let mut order: Vec<usize> = (0..n).collect();
    order.sort_by(|&a, &b| v[a].total_cmp(&v[b]));
    let sorted: Vec<f64> = order.iter().map(|&i| v[i]).collect();
    let spread = sorted[n - 1] - sorted[0];
    if !(spread > 0.0) {
        return Err("the values don't vary, Dixon's Q test is not possible.".into());
    }
    let (low, high) = (sorted[1] - sorted[0], sorted[n - 1] - sorted[n - 2]);
    let index = if high >= low { order[n - 1] } else { order[0] };
    Ok((index, low.max(high) / spread, table.1[n - 3]))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn close(a: f64, b: f64, rtol: f64) {
        assert!((a - b).abs() <= rtol * b.abs(), "{a} != {b}");
    }

    const A: [f64; 5] = [0.412, 0.398, 0.425, 0.405, 0.418];
    const B: [f64; 6] = [0.436, 0.429, 0.452, 0.426, 0.441, 0.447];

    #[test]
    fn t_tests_match_scipy() {
        let w = t_test(&A, Some(&B), 0.0, false, false, Alternative::TwoSided, 0.95).unwrap();
        close(w.statistic, -4.27595054381428, 1e-12);
        close(w.dof, 8.479894977118969, 1e-12);
        close(w.p, 0.0023637328623465383, 1e-9);
        close(w.interval.0.unwrap(), -0.04126540054538839, 1e-10);
        let one = t_test(&A, None, 0.4, false, false, Alternative::Greater, 0.95).unwrap();
        close(one.p, 0.03531107662083156, 1e-9);
        assert_eq!(one.interval.1, None);
        let err = t_test(&[2.0, 2.0], None, 0.0, false, false, Alternative::TwoSided, 0.95).unwrap_err();
        assert!(err.contains("don't vary"));
    }

    #[test]
    fn f_and_anova_match_scipy() {
        let (ratio, _, _, p, (lo, hi)) = f_test(&A, &B, Alternative::TwoSided, 0.95).unwrap();
        close(ratio, 1.09347614410905, 1e-12);
        close(p, 0.9003566058084245, 1e-9);
        close(lo.unwrap(), 0.14800934677710886, 1e-10);
        close(hi.unwrap(), 10.239825439291778, 1e-10);
        let a = anova(&[A.to_vec(), B.to_vec(), vec![0.41, 0.43, 0.42, 0.415]]).unwrap();
        close(a.statistic, 10.865377290617465, 1e-12);
        close(a.p, 0.0020273612232779756, 1e-8);
    }

    #[test]
    fn outlier_tests() {
        let v = [10.1, 10.3, 9.9, 10.2, 10.0, 11.4];
        let (i, g, crit, p) = grubbs(&v, Alternative::TwoSided, 0.95).unwrap();
        assert_eq!(i, 5);
        close(g, 1.9724156693618151, 1e-12);
        close(crit, 1.8871451177787133, 1e-10);
        close(p, 0.010116896596039666, 1e-8);
        let (i, q, crit) = dixon(&[0.189, 0.167, 0.187, 0.183, 0.186, 0.182], 0.95).unwrap();
        assert_eq!((i, crit), (1, 0.625));
        close(q, 0.015 / 0.022, 1e-9);
        assert!(dixon(&[1.0; 11], 0.95).unwrap_err().contains("3 to 10"));
    }
}
