//! Distributions for confidence intervals and tests: Student's t, F and the normal distribution.

/// ln Γ(x) for x > 0: Stirling's series from x ≥ 10, below that through Γ(x) = Γ(x + 1) / x.
pub fn ln_gamma(x: f64) -> f64 {
    let (mut z, mut product) = (x, 1.0);
    while z < 10.0 {
        product *= z;
        z += 1.0;
    }
    let w = 1.0 / (z * z);
    let series = (1.0 / 12.0
        + w * (-1.0 / 360.0 + w * (1.0 / 1260.0 + w * (-1.0 / 1680.0 + w * (1.0 / 1188.0 + w * (-691.0 / 360360.0 + w / 156.0))))))
        / z;
    (z - 0.5) * z.ln() - z + 0.5 * (2.0 * std::f64::consts::PI).ln() + series - product.ln()
}

/// The continued fraction of the incomplete beta function (modified Lentz).
fn beta_fraction(x: f64, a: f64, b: f64) -> f64 {
    const TINY: f64 = 1e-300;
    let clamp = |v: f64| if v.abs() < TINY { TINY } else { v };
    let mut c = 1.0;
    let mut d = 1.0 / clamp(1.0 - (a + b) * x / (a + 1.0));
    let mut h = d;
    for m in 1..300 {
        let m = m as f64;
        let even = m * (b - m) * x / ((a + 2.0 * m - 1.0) * (a + 2.0 * m));
        d = 1.0 / clamp(1.0 + even * d);
        c = clamp(1.0 + even / c);
        h *= d * c;
        let odd = -(a + m) * (a + b + m) * x / ((a + 2.0 * m) * (a + 2.0 * m + 1.0));
        d = 1.0 / clamp(1.0 + odd * d);
        c = clamp(1.0 + odd / c);
        h *= d * c;
        if (d * c - 1.0).abs() < 1e-15 {
            break;
        }
    }
    h
}

/// The regularized incomplete beta function I_x(a, b).
pub fn incomplete_beta(x: f64, a: f64, b: f64) -> f64 {
    if x <= 0.0 {
        return 0.0;
    }
    if x >= 1.0 {
        return 1.0;
    }
    let front = (ln_gamma(a + b) - ln_gamma(a) - ln_gamma(b) + a * x.ln() + b * (1.0 - x).ln()).exp();
    if x < (a + 1.0) / (a + b + 2.0) {
        front * beta_fraction(x, a, b) / a
    } else {
        1.0 - front * beta_fraction(1.0 - x, b, a) / b
    }
}

/// The x with I_x(a, b) = p (bisection, then Newton steps that stay inside the bracket).
pub fn beta_quantile(p: f64, a: f64, b: f64) -> f64 {
    if p <= 0.0 {
        return 0.0;
    }
    if p >= 1.0 {
        return 1.0;
    }
    let ln_beta = ln_gamma(a) + ln_gamma(b) - ln_gamma(a + b);
    let density = |x: f64| ((a - 1.0) * x.ln() + (b - 1.0) * (1.0 - x).ln() - ln_beta).exp();
    let (mut lo, mut hi) = (0.0, 1.0);
    let mut x = 0.5;
    for _ in 0..200 {
        let f = incomplete_beta(x, a, b) - p;
        if f < 0.0 {
            lo = x
        } else {
            hi = x
        }
        let step = f / density(x);
        let next = x - step;
        let next = if step.is_finite() && next > lo && next < hi { next } else { 0.5 * (lo + hi) };
        if (next - x).abs() <= 1e-15 * x.abs().max(1e-300) || hi - lo <= 1e-300 {
            return next;
        }
        x = next;
    }
    x
}

/// P(T ≤ t) for Student's t with `dof` degrees of freedom.
pub fn t_cdf(t: f64, dof: f64) -> f64 {
    let tail = 0.5 * incomplete_beta(dof / (dof + t * t), dof / 2.0, 0.5);
    if t >= 0.0 {
        1.0 - tail
    } else {
        tail
    }
}

/// The p-quantile of Student's t.
pub fn t_quantile(p: f64, dof: f64) -> f64 {
    if p == 0.5 {
        return 0.0;
    }
    // T² = dof (1 - x) / x with x ~ Beta(dof/2, 1/2) and P(|T| > t) = I_x(dof/2, 1/2)
    let tail = 2.0 * p.min(1.0 - p);
    let x = beta_quantile(tail, dof / 2.0, 0.5);
    let t = (dof * (1.0 - x) / x).sqrt();
    if p > 0.5 {
        t
    } else {
        -t
    }
}

/// P(F ≤ f) for the F distribution with `d1` and `d2` degrees of freedom.
pub fn f_cdf(f: f64, d1: f64, d2: f64) -> f64 {
    if f <= 0.0 {
        0.0
    } else {
        incomplete_beta(d1 * f / (d1 * f + d2), d1 / 2.0, d2 / 2.0)
    }
}

/// The p-quantile of the F distribution.
pub fn f_quantile(p: f64, d1: f64, d2: f64) -> f64 {
    let x = beta_quantile(p, d1 / 2.0, d2 / 2.0);
    d2 * x / (d1 * (1.0 - x))
}

/// The p-quantile of the standard normal distribution (Acklam, relative error < 1.2e-9).
pub fn normal_quantile(p: f64) -> f64 {
    const A: [f64; 6] = [-3.969683028665376e+01, 2.209460984245205e+02, -2.759285104469687e+02, 1.383577518672690e+02, -3.066479806614716e+01, 2.506628277459239e+00];
    const B: [f64; 5] = [-5.447609879822406e+01, 1.615858368580409e+02, -1.556989798598866e+02, 6.680131188771972e+01, -1.328068155288572e+01];
    const C: [f64; 6] = [-7.784894002430293e-03, -3.223964580411365e-01, -2.400758277161838e+00, -2.549732539343734e+00, 4.374664141464968e+00, 2.938163982698783e+00];
    const D: [f64; 4] = [7.784695709041462e-03, 3.224671290700398e-01, 2.445134137142996e+00, 3.754408661907416e+00];
    let tail = |q: f64| {
        (((((C[0] * q + C[1]) * q + C[2]) * q + C[3]) * q + C[4]) * q + C[5]) / ((((D[0] * q + D[1]) * q + D[2]) * q + D[3]) * q + 1.0)
    };
    if p < 0.02425 {
        tail((-2.0 * p.ln()).sqrt())
    } else if p > 1.0 - 0.02425 {
        -tail((-2.0 * (1.0 - p).ln()).sqrt())
    } else {
        let q = p - 0.5;
        let r = q * q;
        (((((A[0] * r + A[1]) * r + A[2]) * r + A[3]) * r + A[4]) * r + A[5]) * q
            / (((((B[0] * r + B[1]) * r + B[2]) * r + B[3]) * r + B[4]) * r + 1.0)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn close(a: f64, b: f64, rtol: f64) {
        assert!((a - b).abs() <= rtol * b.abs(), "{a} != {b}");
    }

    #[test]
    fn quantiles_match_scipy() {
        // scipy.stats.t.ppf, f.ppf, norm.ppf
        // dof = 1 is the Cauchy distribution: tan(0.475 π)
        close(t_quantile(0.975, 1.0), (0.475 * std::f64::consts::PI).tan(), 1e-13);
        close(t_quantile(0.975, 4.0), 2.7764451051977987, 1e-12);
        close(t_quantile(0.995, 30.0), 2.7499956535670305, 1e-12);
        close(t_quantile(0.025, 8.479894977118969), -2.2834848429057364, 1e-10);
        close(f_quantile(0.975, 4.0, 5.0), 7.387885751267751, 1e-11);
        close(f_quantile(0.025, 4.0, 5.0), 0.10678660008335832, 1e-11);
        close(normal_quantile(0.975), 1.959963984540054, 1e-9);
        let sqrt_pi = std::f64::consts::PI.sqrt();
        close(ln_gamma(0.5), sqrt_pi.ln(), 1e-14);
        close(ln_gamma(2.5), (0.75 * sqrt_pi).ln(), 1e-14);
        close(ln_gamma(10.0), 362880f64.ln(), 1e-15);
        close(ln_gamma(123.4), 469.3360974421906, 1e-14);
        close(t_cdf(2.5, 3.0), 0.9561466764959673, 1e-13);
        close(f_cdf(1.09347614410905, 4.0, 5.0), 0.5498216970957878, 1e-12);
    }
}
