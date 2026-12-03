#!/usr/bin/env bash
# Compare ../hoodik HEAD to the SHA in HOODIK_REF.
# Prints a warning and exits 0 on mismatch. Exits 1 with --strict.
set -euo pipefail

strict=0
if [ "${1:-}" = "--strict" ]; then
  strict=1
elif [ $# -gt 0 ]; then
  echo "usage: scripts/check-hoodik-pin.sh [--strict]" >&2
  exit 2
fi

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

warn() {
  echo "warning: $*" >&2
  if [ "$strict" -eq 1 ]; then
    exit 1
  fi
  exit 0
}

if [ ! -f HOODIK_REF ]; then
  warn "HOODIK_REF is missing"
fi

pin="$(tr -d '[:space:]' < HOODIK_REF)"
if [[ ! "$pin" =~ ^[0-9a-f]{40}$ ]]; then
  warn "HOODIK_REF must match ^[0-9a-f]{40}$, got: ${pin}"
fi

if ! head="$(git -C ../hoodik rev-parse HEAD 2>/dev/null)"; then
  warn "cannot read ../hoodik HEAD; HOODIK_REF pins ${pin}. Run: just hoodik-checkout-pin"
fi

if [ "$head" != "$pin" ]; then
  warn "../hoodik is at ${head}; HOODIK_REF pins ${pin}. Release builds use the pin. Run: just hoodik-checkout-pin (detaches the sibling checkout)"
fi

echo "hoodik pin matches ${pin}"
