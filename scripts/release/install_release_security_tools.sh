#!/usr/bin/env bash

set -euo pipefail

DEST_DIR="${1:-}"
SYFT_VERSION='1.57.0'
COSIGN_VERSION='3.1.6'

if [ -z "$DEST_DIR" ]; then
  echo "Usage: $0 <destination-dir>" >&2
  exit 1
fi

OS="$(uname -s)"
ARCH="$(uname -m)"

case "${OS}:${ARCH}" in
  Linux:x86_64)
    syft_archive="syft_${SYFT_VERSION}_linux_amd64.tar.gz"
    syft_sha256='9c077a7d43029b3b13e98a8db720661e700c4d58db6352153a06395ae4a2a704'
    cosign_asset='cosign-linux-amd64'
    cosign_sha256='318a99ade4156a0c4113aa983b46c0a0830fa7896a096c63121ee47b610a94c6'
    ;;
  Darwin:x86_64)
    syft_archive="syft_${SYFT_VERSION}_darwin_amd64.tar.gz"
    syft_sha256='f0e8568a9429ac1c8e4ae9e9c399fede5fcd09e4a7348b47b0532baf1c6500c1'
    cosign_asset='cosign-darwin-amd64'
    cosign_sha256='a91eebd5824c1d40a2f3fb730a65f470ec0acf99e5c63dc7b79c322eeb9b5549'
    ;;
  Darwin:arm64)
    syft_archive="syft_${SYFT_VERSION}_darwin_arm64.tar.gz"
    syft_sha256='17012a5a110323bb1069e513a8665f1ae445905c56b4e3f9a9df4f95c5bb6161'
    cosign_asset='cosign-darwin-arm64'
    cosign_sha256='0ce6045c42e9f21427b3a8b70d54b130ca35cdd88a38358cc303fc6fec7366ba'
    ;;
  *)
    echo "Release security tool installation is unsupported on ${OS}/${ARCH}." >&2
    exit 1
    ;;
esac

mkdir -p "$DEST_DIR"
TMP_DIR="$(mktemp -d)"

cleanup() {
  rm -rf "$TMP_DIR"
}

trap cleanup EXIT

sha256_check() {
  local expected="$1"
  local file="$2"

  if command -v sha256sum >/dev/null 2>&1; then
    printf '%s  %s\n' "$expected" "$file" | sha256sum -c -
    return 0
  fi

  if command -v shasum >/dev/null 2>&1; then
    printf '%s  %s\n' "$expected" "$file" | shasum -a 256 -c -
    return 0
  fi

  echo "No SHA-256 verification tool available." >&2
  exit 1
}

download_release_tool() {
  local url="$1"
  local output="$2"

  curl -fsSLo "$output" \
    --retry 3 \
    --retry-delay 2 \
    --retry-connrefused \
    "$url"
}

download_release_tool \
  "https://github.com/anchore/syft/releases/download/v${SYFT_VERSION}/${syft_archive}" \
  "$TMP_DIR/$syft_archive"
sha256_check "$syft_sha256" "$TMP_DIR/$syft_archive"
tar -xzf "$TMP_DIR/$syft_archive" -C "$TMP_DIR"
install "$TMP_DIR/syft" "$DEST_DIR/syft"

download_release_tool \
  "https://github.com/sigstore/cosign/releases/download/v${COSIGN_VERSION}/${cosign_asset}" \
  "$TMP_DIR/$cosign_asset"
sha256_check "$cosign_sha256" "$TMP_DIR/$cosign_asset"
install "$TMP_DIR/$cosign_asset" "$DEST_DIR/cosign"

echo "Installed syft and cosign into $DEST_DIR"
