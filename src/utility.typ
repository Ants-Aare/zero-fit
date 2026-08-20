#let mean(a) = a.sum() / a.len()

#let elementwise-mul(a, b) = a.zip(b).map(x => x.at(0) * x.at(1))

#let elementwise-sub(a, b) = a.zip(b).map(x => x.at(1) - x.at(0))

#let dot(a, b) = elementwise-mul(a, b).sum()

#let sum-of-squares(a) = a.map(x => x * x).sum()

#let variance(a) = {
  let m = mean(a)
  sum-of-squares(a.map(x => x - m)) / a.len()
}

#let r-squared(y, y-pred) = {
  let mean-y = mean(y)
  let ss-res = sum-of-squares(elementwise-sub(y, y-pred))
  let ss-tot = sum-of-squares(y.map(y => y - mean-y))
  if ss-tot == 0 {
    if ss-res == 0 { 1.0 } else { 0.0 }
  } else {
    1 - ss-res / ss-tot
  }
}

#let assert-same-length(arrays) = {
  let lengths = arrays.filter(x => x != none).map(a => a.len())
  assert(
    lengths.dedup().len() == 1,
    message: "regress: all input arrays must have the same length, got lengths " + repr(lengths),
  )
}
