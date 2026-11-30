#!/usr/bin/env bash
# artemis-lts: unit test for version-from-tag.sh. Runs in PR CI.
set -euo pipefail
script="$(dirname "$0")/version-from-tag.sh"
fail=0

expect_ok() {  # tag name code prerelease
  local out
  if ! out=$("$script" "$1" 2>&1); then
    echo "FAIL: '$1' rejected: $out"; fail=1; return
  fi
  local want
  want=$(printf 'version_name=%s\nversion_code=%s\nprerelease=%s' "$2" "$3" "$4")
  if [ "$out" != "$want" ]; then
    echo "FAIL: '$1' gave:"; echo "$out"; echo "expected:"; echo "$want"; fail=1
  else
    echo "ok: $1 -> $3 ($4)"
  fi
}

expect_bad() {
  if "$script" "$1" >/dev/null 2>&1; then
    echo "FAIL: '$1' accepted"; fail=1
  else
    echo "ok: '$1' rejected"
  fi
}

expect_ok v1.0.0-rc.1  1.0.0-rc.1  1000001 true
expect_ok v1.0.0       1.0.0       1000099 false
expect_ok v1.0.1-rc.1  1.0.1-rc.1  1000101 true
expect_ok v1.0.0-rc.98 1.0.0-rc.98 1000098 true
expect_ok v1.2.3       1.2.3       1020399 false
expect_ok v1.99.99     1.99.99     1999999 false
expect_ok v2.0.0-rc.1  2.0.0-rc.1  2000001 true
expect_ok v2099.99.99  2099.99.99  2099999999 false

for bad in '' v 1.0.0 v1.0 v1 v1.0.0.0 v0.1.0 v01.0.0 v1.01.0 v1.0.01 v1.0.08 v1.100.0 v1.0.100 v2100.0.0 \
           v99999.0.0 v1.0.0-rc.0 v1.0.0-rc.99 v1.0.0-rc.01 v1.0.0-rc.100 v1.0.0-rc v1.0.0-rc. v1.0.0-beta.1 \
           v1.0.0-RC.1 v1.0.0-rc.1.1 v1.0.0+build v1.0.0- 'v1.0.0 ' ' v1.0.0' $'v1.0.0\n' 'v1.0.0-rc.1x' \
           V1.0.0 'v1.0.0;id' v-1.0.0; do
  expect_bad "$bad"
done

if [ "$fail" -ne 0 ]; then
  echo "version-from-tag tests FAILED"
  exit 1
fi
echo "version-from-tag tests passed"
