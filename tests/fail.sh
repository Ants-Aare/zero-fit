#!/usr/bin/env sh
# Compile every tests/fail/*.typ and check that it fails with the message
# given in its first line (`// expect: ...`). tytanic has no compile-fail
# tests, so these run separately:  sh tests/fail.sh
cd "$(dirname "$0")/.." || exit 1
status=0
out=$(mktemp -d)
for file in tests/fail/*.typ; do
  expect=$(head -n 1 "$file" | sed 's#^// expect: ##')
  if log=$(typst compile --root . "$file" "$out/out.pdf" 2>&1); then
    echo "FAIL $file: compiled without error"
    status=1
  elif printf '%s' "$log" | tr '\n' ' ' | grep -qF -- "$expect"; then
    echo "  ok $file"
  else
    echo "FAIL $file: expected \"$expect\", got:"
    printf '%s\n' "$log" | head -n 5
    status=1
  fi
done
rm -rf "$out"
exit $status
