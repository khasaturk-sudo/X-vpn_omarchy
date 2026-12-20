#!/usr/bin/env bash
set -euo pipefail

EXPECTED="${1:-aarch64}"
if [[ "$EXPECTED" != "aarch64" ]]; then
  echo "This verifier currently supports only the aarch64 Linux release." >&2
  exit 2
fi

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SIDECAR="$ROOT/sidecar"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

for required in tor-bundle.tar.gz aether-bundle.tar.gz xray-bundle.tar.gz openvpn-bundle.tar.gz extra-bundle.tar.gz x-vpn-helper.bin; do
  [[ -s "$SIDECAR/$required" ]] || { echo "Missing or empty sidecar: $required" >&2; exit 1; }
done

mkdir -p "$TMP/tor" "$TMP/aether" "$TMP/xray" "$TMP/openvpn" "$TMP/extra"
tar -xzf "$SIDECAR/tor-bundle.tar.gz" -C "$TMP/tor"
tar -xzf "$SIDECAR/aether-bundle.tar.gz" -C "$TMP/aether"
tar -xzf "$SIDECAR/xray-bundle.tar.gz" -C "$TMP/xray"
tar -xzf "$SIDECAR/openvpn-bundle.tar.gz" -C "$TMP/openvpn"
tar -xzf "$SIDECAR/extra-bundle.tar.gz" -C "$TMP/extra"
cp "$SIDECAR/x-vpn-helper.bin" "$TMP/x-vpn-helper"

count=0
while IFS= read -r -d '' candidate; do
  if readelf -h "$candidate" >"$TMP/elf-header" 2>/dev/null; then
    count=$((count + 1))
    if ! grep -Eq 'Machine:[[:space:]]+AArch64' "$TMP/elf-header"; then
      echo "Wrong ELF architecture in ARM64 release: $candidate" >&2
      grep 'Machine:' "$TMP/elf-header" >&2 || true
      exit 1
    fi
    echo "ARM64 ELF OK: ${candidate#"$TMP/"}"
  fi
done < <(find "$TMP" -type f -print0)

if [[ "$count" -lt 6 ]]; then
  echo "Expected at least 6 ARM64 ELF binaries/libraries, found $count." >&2
  exit 1
fi

echo "Verified $count AArch64 ELF files across all Linux sidecars."
