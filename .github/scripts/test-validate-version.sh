#!/usr/bin/env bash
set -euo pipefail

script="$(dirname "$0")/validate-version.sh"

for version in v0.1.0 v1.2.3 v1.2.3-rc.1 v1.2.3-01a v1.2.3-alpha-beta \
  v1.2.3-rc.lock.1; do
  if ! bash "$script" "$version"; then
    echo "Expected valid version: $version" >&2
    exit 1
  fi
done

long_identifier=$(printf '%0121d' 0 | tr 0 a)
bash "$script" "v1.2.3-$long_identifier"
if bash "$script" "v1.2.3-${long_identifier}a" >/dev/null 2>&1; then
  echo "Expected a version longer than 128 characters to fail" >&2
  exit 1
fi

for version in '' 1.2.3 v01.2.3 v1.02.3 v1.2.03 v1.2 v1.2.3- \
  v1.2.3-rc..1 v1.2.3-rc.01 v1.2.3-rc.lock v1.2.3+build v1.2.3-rc+build \
  v1.2.3/other "v1.2.3
other"; do
  if bash "$script" "$version" >/dev/null 2>&1; then
    echo "Expected invalid version: $version" >&2
    exit 1
  fi
done

echo "Version validation tests passed."
