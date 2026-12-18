"""Generate tests/fixtures.typ: datasets and reference fits computed with
numpy/scipy, used by the tytanic tests.

    python3 tests/fixtures.py

Conventions (same as zero-fit):
  * no uncertainties     -> ordinary least squares, cov = s² (JᵀJ)⁻¹
  * y uncertainties      -> weighted least squares, cov = (JᵀWJ)⁻¹ (absolute σ)
  * x (and y) uncert.    -> effective variance: σ² = σy² + (f'(x) σx)², iterated
  * R² is always unweighted, χ² = Σ ((y - f) / σ)²
"""

import pathlib

import numpy as np
from scipy.optimize import curve_fit

rng = np.random.default_rng(20261116)
r4 = lambda a: np.round(np.asarray(a, dtype=float), 4)


def numeric_dfdx(f, x, p, h=1e-6):
    step = h * np.maximum(np.abs(x), 1.0)
    return (f(x + step, *p) - f(x - step, *p)) / (2 * step)


def fit(f, x, y, p0, yerr=None, xerr=None, dfdx=None):
    x, y = np.asarray(x, float), np.asarray(y, float)
    n = len(x)
    if xerr is None and yerr is None:
        p, cov = curve_fit(f, x, y, p0=p0, maxfev=100000, xtol=1e-15, ftol=1e-15, gtol=1e-15)
        method, chi2 = "ordinary least squares", None
    elif xerr is None:
        p, cov = curve_fit(f, x, y, p0=p0, sigma=yerr, absolute_sigma=True, maxfev=100000,
                           xtol=1e-15, ftol=1e-15, gtol=1e-15)
        method = "weighted least squares"
        chi2 = float(np.sum(((y - f(x, *p)) / yerr) ** 2))
    else:
        dfdx = dfdx or (lambda x, *p: numeric_dfdx(f, x, p))
        sy = np.zeros(n) if yerr is None else np.asarray(yerr, float)
        p = np.asarray(p0, float)
        # same start as zero-fit: plain (or y-weighted) fit first
        p, _ = curve_fit(f, x, y, p0=p, sigma=None if yerr is None else sy, maxfev=100000,
                         xtol=1e-15, ftol=1e-15, gtol=1e-15)
        for _ in range(200):
            sigma = np.sqrt(sy ** 2 + (dfdx(x, *p) * np.asarray(xerr)) ** 2)
            p_new, cov = curve_fit(f, x, y, p0=p, sigma=sigma, absolute_sigma=True, maxfev=100000,
                                   xtol=1e-15, ftol=1e-15, gtol=1e-15)
            done = np.max(np.abs(p_new - p) / (np.abs(p) + 1e-300)) < 1e-13
            p = p_new
            if done:
                break
        sigma = np.sqrt(sy ** 2 + (dfdx(x, *p) * np.asarray(xerr)) ** 2)
        _, cov = curve_fit(f, x, y, p0=p, sigma=sigma, absolute_sigma=True, maxfev=100000,
                           xtol=1e-15, ftol=1e-15, gtol=1e-15)
        method = "effective variance"
        chi2 = float(np.sum(((y - f(x, *p)) / sigma) ** 2))
    res = y - f(x, *p)
    r2 = 1 - np.sum(res ** 2) / np.sum((y - y.mean()) ** 2)
    out = {
        "values": [float(v) for v in p],
        "errors": [float(v) for v in np.sqrt(np.diag(cov))],
        "r-squared": float(r2),
        "method": method,
        "dof": n - len(p),
    }
    if chi2 is not None:
        out["chi-squared"] = chi2
        out["reduced-chi-squared"] = chi2 / (n - len(p))
    return out


# --- models ------------------------------------------------------------------
lin = lambda x, a, b: a * x + b
quad = lambda x, a, b, c: a * x**2 + b * x + c
cubic = lambda x, a, b, c, d: a * x**3 + b * x**2 + c * x + d
expo = lambda x, a, b: a * np.exp(b * x)
loga = lambda x, a, b: a * np.log(x) + b
powr = lambda x, a, b: a * x**b
mm = lambda s, V, K: V * s / (K + s)
rational = lambda x, a, b: a / (x + b)
decay = lambda t, A, k, c: A * np.exp(-k * t) + c
gauss = lambda x, A, mu, s: A * np.exp(-((x - mu) ** 2) / (2 * s**2))
hill = lambda x, K, n: 1 / (1 + (K / x) ** n)
sine = lambda x, A, w, phi: A * np.sin(w * x + phi)

datasets = {}


def add(name, x, y, yerr=None, xerr=None, refs=None, **extra):
    d = {"x": r4(x), "y": r4(y)}
    if yerr is not None:
        d["yerr"] = r4(yerr)
    if xerr is not None:
        d["xerr"] = r4(xerr)
    d.update(extra)
    datasets[name] = (d, refs or {})


def with_refs(name, f, p0, x, y, yerr=None, xerr=None, names=None, kinds=("ols", "wls", "ev"), **extra):
    x, y = r4(x), r4(y)
    yerr = None if yerr is None else r4(yerr)
    xerr = None if xerr is None else r4(xerr)
    refs = {}
    if "ols" in kinds:
        refs["ols"] = fit(f, x, y, p0)
    if "wls" in kinds:
        refs["wls"] = fit(f, x, y, p0, yerr=yerr)
    if "ev" in kinds:
        refs["ev"] = fit(f, x, y, p0, yerr=yerr, xerr=xerr)
    if "evx" in kinds:  # only x uncertainties
        refs["evx"] = fit(f, x, y, p0, xerr=xerr)
    for r in refs.values():
        r["names"] = names
    add(name, x, y, yerr, xerr, refs, **extra)


x = np.arange(0, 12)
with_refs("linear", lin, [1, 0], x, 2.5 * x + 1.2 + rng.normal(0, 0.4, x.size),
          yerr=rng.uniform(0.3, 0.6, x.size), xerr=rng.uniform(0.1, 0.2, x.size),
          names=["a", "b"], kinds=("ols", "wls", "ev", "evx"))

x = np.arange(-3, 3.01, 0.5)
with_refs("quadratic", quad, [1, 1, 1], x, 0.8 * x**2 - 1.5 * x + 2 + rng.normal(0, 0.3, x.size),
          yerr=rng.uniform(0.2, 0.4, x.size), xerr=np.full(x.size, 0.05), names=["a", "b", "c"])

x = np.arange(0, 11.0)
with_refs("cubic", cubic, [1, 1, 1, 1], x, 0.05 * x**3 - 0.6 * x**2 + 1.2 * x + 3 + rng.normal(0, 0.2, x.size),
          yerr=np.full(x.size, 0.2), xerr=np.full(x.size, 0.05), names=["a", "b", "c", "d"])

x = np.arange(0, 5.01, 0.25)
y = 3.2 * np.exp(-0.65 * x) * (1 + rng.normal(0, 0.02, x.size))
with_refs("exponential", expo, [3, -0.6], x, y, yerr=0.02 * y + 0.005, xerr=np.full(x.size, 0.02),
          names=["a", "b"])

x = np.arange(0, 6.01, 0.5)
y = -2.0 * np.exp(0.3 * x) + rng.normal(0, 0.05, x.size)
with_refs("exponential-negative", expo, [-2, 0.3], x, y, names=["a", "b"], kinds=("ols",))

x = np.geomspace(1, 30, 15)
with_refs("logarithmic", loga, [1, 0], x, 2.1 * np.log(x) + 0.5 + rng.normal(0, 0.1, x.size),
          yerr=np.full(x.size, 0.1), xerr=0.03 * x, names=["a", "b"])

x = np.linspace(0.5, 10, 12)
y = 1.8 * x**1.5 * (1 + rng.normal(0, 0.02, x.size))
with_refs("power", powr, [1, 1], x, y, yerr=0.02 * y + 0.01, xerr=np.full(x.size, 0.05), names=["a", "b"])

s = np.array([0.05, 0.1, 0.25, 0.5, 1, 2, 4, 8, 16, 32])
v = 120 * s / (1.3 + s) * (1 + rng.normal(0, 0.03, s.size))
with_refs("michaelis-menten", mm, [100, 1], s, v, yerr=0.03 * v + 0.5, xerr=0.02 * s, names=["V", "K-M"])

x = np.arange(0, 8.01, 0.5)
with_refs("rational", rational, [1, 1], x, 5 / (x + 1.5) + rng.normal(0, 0.02, x.size),
          yerr=np.full(x.size, 0.02), names=["a", "b"], kinds=("ols", "wls"))

t = np.arange(0, 10.01, 0.5)
with_refs("decay", decay, [5, 0.8, 2], t, 5 * np.exp(-0.8 * t) + 2 + rng.normal(0, 0.05, t.size),
          yerr=np.full(t.size, 0.05), names=["A", "k", "c"], kinds=("ols", "wls"))

x = np.linspace(0, 10, 31)
with_refs("gaussian", gauss, [4, 6, 1], x, 4 * np.exp(-((x - 6.2) ** 2) / (2 * 0.9**2)) + rng.normal(0, 0.05, x.size),
          names=["A", "mu", "sigma"], kinds=("ols",))

x = np.geomspace(0.1, 100, 16)
with_refs("hill", hill, [5, 2], x, 1 / (1 + (4.5 / x) ** 1.7) + rng.normal(0, 0.01, x.size),
          names=["K", "n"], kinds=("ols",))

x = np.linspace(0, 12, 40)
with_refs("sine", sine, [2, 1.2, 0.3], x, 2.3 * np.sin(1.25 * x + 0.4) + rng.normal(0, 0.05, x.size),
          names=["A", "omega", "phi"], kinds=("ols",))


# --- linearised fits: a straight line through the transformed data ---------
# log-linear (exponential): ln|y| = ln|a| + b x, log-log (power): ln|y| =
# ln|a| + b ln x. Uncertainties propagated to first order, a = ±e^A with
# σa = |a| σA. R² on the original data, χ² from the line fit.
def linearised(name, f, log_x, label, kinds=("ols", "wls", "ev")):
    d, refs = datasets[name]
    x, y = d["x"], d["y"]
    sign = 1.0 if np.all(y > 0) else -1.0
    X = np.log(x) if log_x else x
    Y = np.log(sign * y)
    for kind in kinds:
        yerr = d["yerr"] / np.abs(y) if kind in ("wls", "ev") else None
        xerr = (d["xerr"] / x if log_x else d["xerr"]) if kind == "ev" else None
        line = fit(lin, X, Y, [1, 0], yerr=yerr, xerr=xerr)
        (b, A), (sb, sA) = line["values"], line["errors"]
        a = sign * np.exp(A)
        res = y - f(x, a, b)
        out = {
            "values": [float(a), float(b)],
            "errors": [float(abs(a) * sA), float(sb)],
            "r-squared": float(1 - np.sum(res**2) / np.sum((y - y.mean()) ** 2)),
            "method": f"{label} ({line['method']})",
            "dof": line["dof"],
            "names": ["a", "b"],
        }
        for key in ("chi-squared", "reduced-chi-squared"):
            if key in line:
                out[key] = line[key]
        refs["linearised-" + kind] = out


linearised("exponential", expo, False, "log-linear")
linearised("exponential-negative", expo, False, "log-linear", kinds=("ols",))
linearised("power", powr, True, "log-log")

# --- descriptive statistics (numpy, sample statistics with ddof = 1) -------
stats = {}


def describe(x):
    x = np.asarray(x, float)
    values, counts = np.unique(x, return_counts=True)
    order = {v: i for i, v in reversed(list(enumerate(x)))}  # first appearance
    modes = sorted(values[counts == counts.max()], key=lambda v: order[v])
    return {
        "n": int(x.size),
        "mean": float(x.mean()),
        "standard-error": float(x.std(ddof=1) / np.sqrt(x.size)),
        "median": float(np.median(x)),
        "mode": None if counts.max() == 1 else [float(v) for v in modes],  # none without repeats
        "variance": float(x.var(ddof=1)),
        "std": float(x.std(ddof=1)),
        "min": float(x.min()),
        "max": float(x.max()),
        "percentiles": {f"p{q}": float(np.percentile(x, q)) for q in (0, 5, 25, 50, 75, 95, 100)},
    }


odd = np.round(rng.normal(12.0, 0.4, 11), 2)
odd[3] = odd[7] = odd[9]  # a repeated value for the mode
stats["stats_odd"] = {"x": odd, "ref": describe(odd)}

even = np.round(rng.normal(-3.0, 2.0, 8), 3)
even_err = np.round(rng.uniform(0.1, 0.5, 8), 3)
w = 1 / even_err**2
ref = describe(even)
ref["weighted-mean"] = float(np.sum(w * even) / np.sum(w))
ref["weighted-error"] = float(1 / np.sqrt(np.sum(w)))
stats["stats_even"] = {"x": even, "err": even_err, "ref": ref}

px = np.round(np.linspace(1, 10, 9) + rng.normal(0, 0.3, 9), 3)
py = np.round(-0.7 * px + 4 + rng.normal(0, 0.8, 9), 3)
stats["stats_pair"] = {
    "x": px,
    "y": py,
    "ref": {
        "covariance": float(np.cov(px, py, ddof=1)[0, 1]),
        "correlation": float(np.corrcoef(px, py)[0, 1]),
    },
}

# --- write Typst -----------------------------------------------------------
def typ(v):
    if isinstance(v, dict):
        if not v:
            return "(:)"
        return "(" + ", ".join(f"{k}: {typ(x)}" for k, x in v.items()) + ")"
    if isinstance(v, (list, tuple, np.ndarray)):
        items = [typ(x) for x in v]
        return "(" + ", ".join(items) + ("," if len(items) == 1 else "") + ")"
    if isinstance(v, str):
        return '"' + v + '"'
    if v is None:
        return "none"
    if isinstance(v, (bool, np.bool_)):
        return "true" if v else "false"
    if isinstance(v, (int, np.integer)):
        return str(int(v))
    return repr(float(v))


lines = [
    "// Generated by tests/fixtures.py — do not edit by hand.",
    "// Reference values: scipy.optimize.curve_fit (see fixtures.py).",
    "",
]
for name, (data, refs) in datasets.items():
    entry = dict(data)
    entry["ref"] = refs
    lines.append(f"#let {name.replace('-', '_')} = {typ(entry)}")
    lines.append("")

for name, entry in stats.items():
    lines.append(f"#let {name} = {typ(entry)}")
    lines.append("")

out = pathlib.Path(__file__).with_name("fixtures.typ")
out.write_text("\n".join(lines))
print(f"wrote {out}")
