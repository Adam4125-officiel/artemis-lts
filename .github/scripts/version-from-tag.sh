#!/usr/bin/env bash
# artemis-lts: derive versionName, versionCode and the pre-release flag from a release tag (DECISIONS 7, 10).
#
# Usage: version-from-tag.sh <tag>
#   Tags: vMAJOR.MINOR.PATCH (stable) or vMAJOR.MINOR.PATCH-rc.N (pre-release), no leading zeros,
#   MAJOR 1..2099, MINOR 0..99, PATCH 0..99, N 1..98.
#   versionCode = MAJOR*1000000 + MINOR*10000 + PATCH*100 + (N for -rc.N, 99 for stable)
#   so v1.0.0-rc.1 -> 1000001, v1.0.0 -> 1000099, v1.0.1-rc.1 -> 1000101.
#
# Prints three lines (suitable for appending to $GITHUB_OUTPUT):
#   version_name=1.0.0-rc.1
#   version_code=1000001
#   prerelease=true
# Exits 1 with a message on stderr for any other tag.
set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "usage: $0 <tag>" >&2
  exit 2
fi
tag=$1

num='(0|[1-9][0-9]*)'
re="^v${num}\.${num}\.${num}(-rc\.([1-9][0-9]*))?\$"
if ! [[ $tag =~ $re ]]; then
  echo "error: tag '$tag' is not vMAJOR.MINOR.PATCH or vMAJOR.MINOR.PATCH-rc.N (no leading zeros)" >&2
  exit 1
fi
major=${BASH_REMATCH[1]}
minor=${BASH_REMATCH[2]}
patch=${BASH_REMATCH[3]}
rc=${BASH_REMATCH[5]}

# Length checks first so the arithmetic below never sees a huge number.
if [ ${#major} -gt 4 ] || [ ${#minor} -gt 2 ] || [ ${#patch} -gt 2 ] || [ ${#rc} -gt 2 ]; then
  echo "error: tag '$tag' has a component out of range" >&2
  exit 1
fi
if [ "$major" -lt 1 ] || [ "$major" -gt 2099 ]; then
  echo "error: MAJOR must be 1..2099 in '$tag'" >&2
  exit 1
fi
# MINOR and PATCH are 0..99 by the length check.
if [ -n "$rc" ]; then
  if [ "$rc" -gt 98 ]; then
    echo "error: rc number must be 1..98 in '$tag'" >&2
    exit 1
  fi
  suffix=$rc
  prerelease=true
else
  suffix=99
  prerelease=false
fi

code=$(( major * 1000000 + minor * 10000 + patch * 100 + suffix ))
echo "version_name=${tag#v}"
echo "version_code=$code"
echo "prerelease=$prerelease"
