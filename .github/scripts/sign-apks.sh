#!/usr/bin/env bash
# artemis-lts: sign and verify release APKs (DECISIONS 5, BUILD-AND-RELEASE.md "Signing").
#
#   sign-apks.sh sign   <unsigned-dir> <out-dir> <version-name>
#   sign-apks.sh verify <signed-dir> <version-name>
#
# sign: takes exactly the five release-unsigned APKs AGP produces for nonRoot_game (four ABIs + universal),
#   zipaligns each (16 KB pages for native libraries), signs it with APK signature schemes v1+v2+v3 (minSdk 21
#   needs v1) and writes ArtemisLTS-<version-name>-<abi|universal>.apk to <out-dir>, then verifies every output.
# verify: checks that <signed-dir> holds exactly the five ArtemisLTS-*.apk files, each 16 KB aligned, verifying
#   with v1, v2 and v3, with exactly one signer whose certificate SHA-256 is EXPECTED_CERT_SHA256.
#
# Environment:
#   BUILD_TOOLS_DIR       Android SDK build-tools directory with zipalign and apksigner (required)
#   EXPECTED_CERT_SHA256  pinned signing certificate SHA-256, hex with or without colons (required)
#   KEYSTORE_FILE, KEYSTORE_PASSWORD, KEY_ALIAS  (sign only, required)
#   KEY_PASSWORD          (sign only, optional; defaults to KEYSTORE_PASSWORD, as in a PKCS12 keystore)
#
# Passwords reach apksigner as "env:NAME" references, never on a command line. Do not run this with `set -x`.
# Fails (non-zero) on any missing or extra APK, any verification failure and any certificate mismatch.
set -euo pipefail
umask 077

ABIS=(arm64-v8a armeabi-v7a x86 x86_64 universal)

die() { echo "error: $*" >&2; exit 1; }

: "${BUILD_TOOLS_DIR:?BUILD_TOOLS_DIR is required}"
: "${EXPECTED_CERT_SHA256:?EXPECTED_CERT_SHA256 is required}"
ZIPALIGN="$BUILD_TOOLS_DIR/zipalign"
APKSIGNER="$BUILD_TOOLS_DIR/apksigner"
[ -x "$ZIPALIGN" ] || die "zipalign not found in $BUILD_TOOLS_DIR"
[ -x "$APKSIGNER" ] || die "apksigner not found in $BUILD_TOOLS_DIR"

normalize() { tr -d ': \n' | tr 'A-F' 'a-f'; }
expected=$(printf '%s' "$EXPECTED_CERT_SHA256" | normalize)
[[ $expected =~ ^[0-9a-f]{64}$ ]] || die "EXPECTED_CERT_SHA256 is not a SHA-256 fingerprint"

# Exactly the expected set of files matching a glob, no more, no less.
check_set() {  # dir prefix suffix
  local dir=$1 prefix=$2 suffix=$3 abi n
  for abi in "${ABIS[@]}"; do
    [ -f "$dir/$prefix$abi$suffix" ] || die "missing $dir/$prefix$abi$suffix"
  done
  n=$(find "$dir" -maxdepth 1 -type f -name '*.apk' | wc -l)
  [ "$n" -eq "${#ABIS[@]}" ] || die "expected ${#ABIS[@]} APKs in $dir, found $n"
}

verify_one() {
  local apk=$1 out signers digests digest
  "$ZIPALIGN" -c -P 16 4 "$apk" >/dev/null || die "$apk: not 16 KB zip-aligned"
  out=$("$APKSIGNER" verify --verbose --print-certs "$apk") || die "$apk: apksigner verify failed"
  for scheme in 'v1 scheme (JAR signing)' 'v2 scheme (APK Signature Scheme v2)' 'v3 scheme (APK Signature Scheme v3)'; do
    grep -qxF "Verified using $scheme: true" <<<"$out" || die "$apk: not verified with $scheme"
  done
  signers=$(grep -c '^Signer #[0-9]* certificate SHA-256 digest: ' <<<"$out" || true)
  [ "$signers" -eq 1 ] || die "$apk: expected exactly 1 signer, found $signers"
  grep -qxF 'Number of signers: 1' <<<"$out" || die "$apk: apksigner does not report exactly 1 signer"
  digests=$(sed -n 's/^Signer #1 certificate SHA-256 digest: //p' <<<"$out")
  digest=$(printf '%s' "$digests" | normalize)
  if [ "$digest" != "$expected" ]; then
    die "$apk: signing certificate SHA-256 $digest does not match the pinned $expected"
  fi
  grep -E '^(Verified using|Number of signers|Signer #1 certificate (DN|SHA-256))' <<<"$out" | sed 's/^/    /'
  echo "verified: $(basename "$apk") (16 KB aligned, v1+v2+v3, 1 signer, certificate matches the pin)"
}

verify_dir() {
  local dir=$1 abi
  check_set "$dir" "ArtemisLTS-$VERSION_NAME-" '.apk'
  for abi in "${ABIS[@]}"; do
    verify_one "$dir/ArtemisLTS-$VERSION_NAME-$abi.apk"
  done
}

cmd=${1:-}
case "$cmd" in
  sign)
    [ "$#" -eq 4 ] || die "usage: $0 sign <unsigned-dir> <out-dir> <version-name>"
    in_dir=$2 out_dir=$3 VERSION_NAME=$4
    : "${KEYSTORE_FILE:?KEYSTORE_FILE is required}"
    : "${KEY_ALIAS:?KEY_ALIAS is required}"
    [ -n "${KEYSTORE_PASSWORD:-}" ] || die "KEYSTORE_PASSWORD is required"
    [ -f "$KEYSTORE_FILE" ] || die "keystore file not found"
    export KEYSTORE_PASSWORD
    export KEY_PASSWORD="${KEY_PASSWORD:-$KEYSTORE_PASSWORD}"
    [[ $VERSION_NAME =~ ^[0-9A-Za-z.-]+$ ]] || die "bad version name"

    check_set "$in_dir" 'app-nonRoot_game-' '-release-unsigned.apk'
    mkdir -p "$out_dir"
    [ -z "$(find "$out_dir" -maxdepth 1 -name '*.apk' -print -quit)" ] || die "$out_dir already has APKs"
    work=$(mktemp -d)
    trap 'rm -rf "$work"' EXIT
    for abi in "${ABIS[@]}"; do
      src="$in_dir/app-nonRoot_game-$abi-release-unsigned.apk"
      aligned="$work/$abi-aligned.apk"
      dst="$out_dir/ArtemisLTS-$VERSION_NAME-$abi.apk"
      "$ZIPALIGN" -f -P 16 4 "$src" "$aligned"
      "$APKSIGNER" sign \
        --ks "$KEYSTORE_FILE" --ks-pass env:KEYSTORE_PASSWORD \
        --ks-key-alias "$KEY_ALIAS" --key-pass env:KEY_PASSWORD \
        --v1-signing-enabled true --v2-signing-enabled true --v3-signing-enabled true \
        --v4-signing-enabled false --alignment-preserved \
        --out "$dst" "$aligned"
      echo "signed: $(basename "$dst")"
    done
    verify_dir "$out_dir"
    ;;
  verify)
    [ "$#" -eq 3 ] || die "usage: $0 verify <signed-dir> <version-name>"
    VERSION_NAME=$3
    verify_dir "$2"
    ;;
  *)
    die "usage: $0 sign <unsigned-dir> <out-dir> <version-name> | verify <signed-dir> <version-name>"
    ;;
esac
