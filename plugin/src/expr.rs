use ciborium::Value;

#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Op {
    Num(f64),
    X,
    Param(usize),
    Add,
    Sub,
    Mul,
    Div,
    Neg,
    Pow,
    Exp,
    Ln,
    Sqrt,
    Abs,
    Sin,
    Cos,
    Tan,
    Asin,
    Acos,
    Atan,
    Sinh,
    Cosh,
    Tanh,
}

impl Op {
    fn from_name(name: &str) -> Option<Op> {
        Some(match name {
            "add" => Op::Add,
            "sub" => Op::Sub,
            "mul" => Op::Mul,
            "div" => Op::Div,
            "neg" => Op::Neg,
            "pow" => Op::Pow,
            "exp" => Op::Exp,
            "ln" => Op::Ln,
            "sqrt" => Op::Sqrt,
            "abs" => Op::Abs,
            "sin" => Op::Sin,
            "cos" => Op::Cos,
            "tan" => Op::Tan,
            "asin" => Op::Asin,
            "acos" => Op::Acos,
            "atan" => Op::Atan,
            "sinh" => Op::Sinh,
            "cosh" => Op::Cosh,
            "tanh" => Op::Tanh,
            _ => return None,
        })
    }

    fn arity(self) -> (usize, usize) {
        match self {
            Op::Num(_) | Op::X | Op::Param(_) => (0, 0),
            Op::Add | Op::Mul | Op::Sub => (1, usize::MAX),
            Op::Div | Op::Pow => (2, 2),
            _ => (1, 1),
        }
    }
}

#[derive(Clone, Debug)]
pub struct Node {
    pub op: Op,
    pub children: Vec<usize>,
}

#[derive(Clone, Debug)]
pub struct Tape {
    pub nodes: Vec<Node>,
    pub n_params: usize,
}

pub fn as_f64(v: &Value) -> Option<f64> {
    match v {
        Value::Float(f) => Some(*f),
        Value::Integer(i) => {
            let i: i128 = (*i).into();
            Some(i as f64)
        }
        _ => None,
    }
}

impl Tape {
    pub fn from_value(value: &Value, n_params: usize) -> Result<Tape, String> {
        let mut tape = Tape { nodes: Vec::new(), n_params };
        tape.push(value)?;
        Ok(tape)
    }

    /// Whether the expression contains x: needed to fit it, not to evaluate it (a derivative can be constant).
    pub fn uses_x(&self) -> bool {
        self.nodes.iter().any(|n| n.op == Op::X)
    }

    fn push(&mut self, value: &Value) -> Result<usize, String> {
        let items = match value {
            Value::Array(items) if !items.is_empty() => items,
            other => return Err(format!("malformed expression node: {other:?}")),
        };
        let head = match &items[0] {
            Value::Text(t) => t.as_str(),
            other => return Err(format!("malformed expression head: {other:?}")),
        };
        let op = match head {
            "num" => Op::Num(
                items
                    .get(1)
                    .and_then(as_f64)
                    .ok_or("constant node without a number")?,
            ),
            "x" => Op::X,
            "p" => {
                let index = items
                    .get(1)
                    .and_then(as_f64)
                    .ok_or("parameter node without an index")? as usize;
                if index >= self.n_params {
                    return Err(format!("parameter index {index} out of range"));
                }
                Op::Param(index)
            }
            name => Op::from_name(name).ok_or_else(|| format!("unknown operation \"{name}\""))?,
        };
        let child_values: &[Value] = match op {
            Op::Num(_) | Op::Param(_) | Op::X => &[],
            _ => &items[1..],
        };
        let (min, max) = op.arity();
        if child_values.len() < min || child_values.len() > max {
            return Err(format!(
                "operation \"{head}\" got {} operands",
                child_values.len()
            ));
        }
        let mut children = Vec::with_capacity(child_values.len());
        for child in child_values {
            children.push(self.push(child)?);
        }
        self.nodes.push(Node { op, children });
        Ok(self.nodes.len() - 1)
    }

    pub fn forward(&self, x: f64, p: &[f64], vals: &mut [f64]) -> f64 {
        for (i, node) in self.nodes.iter().enumerate() {
            let c = &node.children;
            let v = |k: usize| vals[c[k]];
            let value = match node.op {
                Op::Num(n) => n,
                Op::X => x,
                Op::Param(j) => p[j],
                Op::Add => c.iter().map(|&k| vals[k]).sum(),
                Op::Sub => {
                    if c.len() == 1 {
                        -v(0)
                    } else {
                        v(0) - c[1..].iter().map(|&k| vals[k]).sum::<f64>()
                    }
                }
                Op::Mul => c.iter().map(|&k| vals[k]).product(),
                Op::Div => v(0) / v(1),
                Op::Neg => -v(0),
                Op::Pow => pow(v(0), v(1)),
                Op::Exp => v(0).exp(),
                Op::Ln => v(0).ln(),
                Op::Sqrt => v(0).sqrt(),
                Op::Abs => v(0).abs(),
                Op::Sin => v(0).sin(),
                Op::Cos => v(0).cos(),
                Op::Tan => v(0).tan(),
                Op::Asin => v(0).asin(),
                Op::Acos => v(0).acos(),
                Op::Atan => v(0).atan(),
                Op::Sinh => v(0).sinh(),
                Op::Cosh => v(0).cosh(),
                Op::Tanh => v(0).tanh(),
            };
            vals[i] = value;
        }
        vals[self.nodes.len() - 1]
    }

    pub fn gradient(
        &self,
        x: f64,
        p: &[f64],
        vals: &mut [f64],
        adj: &mut [f64],
        grad: &mut [f64],
    ) -> (f64, f64) {
        let f = self.forward(x, p, vals);
        adj.iter_mut().for_each(|a| *a = 0.0);
        grad.iter_mut().for_each(|g| *g = 0.0);
        let mut dfdx = 0.0;
        let root = self.nodes.len() - 1;
        adj[root] = 1.0;
        for i in (0..self.nodes.len()).rev() {
            let a = adj[i];
            if a == 0.0 {
                continue;
            }
            let node = &self.nodes[i];
            let c = &node.children;
            let value = vals[i];
            match node.op {
                Op::Num(_) => {}
                Op::X => dfdx += a,
                Op::Param(j) => grad[j] += a,
                Op::Add => c.iter().for_each(|&k| adj[k] += a),
                Op::Sub => {
                    if c.len() == 1 {
                        adj[c[0]] -= a;
                    } else {
                        adj[c[0]] += a;
                        c[1..].iter().for_each(|&k| adj[k] -= a);
                    }
                }
                Op::Mul => {
                    // Product of the other factors, computed directly so that
                    // zero factors are handled correctly.
                    for (m, &k) in c.iter().enumerate() {
                        let others: f64 = c
                            .iter()
                            .enumerate()
                            .filter(|&(n, _)| n != m)
                            .map(|(_, &kk)| vals[kk])
                            .product();
                        adj[k] += a * others;
                    }
                }
                Op::Div => {
                    let (u, w) = (vals[c[0]], vals[c[1]]);
                    adj[c[0]] += a / w;
                    adj[c[1]] -= a * u / (w * w);
                }
                Op::Neg => adj[c[0]] -= a,
                Op::Pow => {
                    let (b, e) = (vals[c[0]], vals[c[1]]);
                    let db = if e == 0.0 { 0.0 } else { e * pow(b, e - 1.0) };
                    adj[c[0]] += a * db;
                    if b > 0.0 {
                        adj[c[1]] += a * value * b.ln();
                    } else if !is_constant(&self.nodes, c[1]) {
                        // d/de b^e is undefined for b ≤ 0 unless e is fixed.
                        adj[c[1]] += a * f64::NAN;
                    }
                }
                Op::Exp => adj[c[0]] += a * value,
                Op::Ln => adj[c[0]] += a / vals[c[0]],
                Op::Sqrt => adj[c[0]] += a / (2.0 * value),
                Op::Abs => adj[c[0]] += a * vals[c[0]].signum(),
                Op::Sin => adj[c[0]] += a * vals[c[0]].cos(),
                Op::Cos => adj[c[0]] -= a * vals[c[0]].sin(),
                Op::Tan => adj[c[0]] += a * (1.0 + value * value),
                Op::Asin => adj[c[0]] += a / (1.0 - vals[c[0]].powi(2)).sqrt(),
                Op::Acos => adj[c[0]] -= a / (1.0 - vals[c[0]].powi(2)).sqrt(),
                Op::Atan => adj[c[0]] += a / (1.0 + vals[c[0]].powi(2)),
                Op::Sinh => adj[c[0]] += a * vals[c[0]].cosh(),
                Op::Cosh => adj[c[0]] += a * vals[c[0]].sinh(),
                Op::Tanh => adj[c[0]] += a * (1.0 - value * value),
            }
        }
        (f, dfdx)
    }
}

#[derive(Default)]
pub struct Builder {
    nodes: Vec<Node>,
}

impl Builder {
    fn push(&mut self, op: Op, children: Vec<usize>) -> usize {
        self.nodes.push(Node { op, children });
        self.nodes.len() - 1
    }
    pub fn x(&mut self) -> usize {
        self.push(Op::X, vec![])
    }
    pub fn p(&mut self, index: usize) -> usize {
        self.push(Op::Param(index), vec![])
    }
    pub fn op(&mut self, op: Op, children: Vec<usize>) -> usize {
        self.push(op, children)
    }
    pub fn finish(self, n_params: usize) -> Tape {
        Tape { nodes: self.nodes, n_params }
    }
}

fn is_constant(nodes: &[Node], index: usize) -> bool {
    let node = &nodes[index];
    match node.op {
        Op::Num(_) => true,
        Op::X | Op::Param(_) => false,
        _ => node.children.iter().all(|&k| is_constant(nodes, k)),
    }
}

pub fn pow(b: f64, e: f64) -> f64 {
    if b < 0.0 && e.fract() == 0.0 && e.abs() < 1e9 {
        b.powi(e as i32)
    } else {
        b.powf(e)
    }
}
