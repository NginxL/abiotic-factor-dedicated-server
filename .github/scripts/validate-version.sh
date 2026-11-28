#!/usr/bin/env bash
set -euo pipefail

export LC_ALL=C
version=${1-}
number='(0|[1-9][0-9]*)'
pattern="^v${number}\.${number}\.${number}(-[0-9A-Za-z-]+(\.[0-9A-Za-z-]+)*)?$"

if [[ ${#version} -gt 128 || ! $version =~ $pattern ]]; then
  echo "Invalid version '$version': expected vMAJOR.MINOR.PATCH with an optional prerelease; build metadata is not supported." >&2
  exit 1
fi

if ! git check-ref-format "refs/tags/$version"; then
  echo "Invalid version '$version': not a valid Git tag." >&2
  exit 1
fi

if [[ $version == *-* ]]; then
  prerelease=${version#*-}
  IFS=. read -r -a identifiers <<< "$prerelease"
  for identifier in "${identifiers[@]}"; do
    if [[ $identifier =~ ^0[0-9]+$ ]]; then
      echo "Invalid version '$version': numeric prerelease identifiers cannot have leading zeroes." >&2
      exit 1
    fi
  done
fi
