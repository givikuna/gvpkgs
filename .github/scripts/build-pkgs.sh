#!/usr/bin/env bash

set -uo pipefail

: "${SYSTEM:?SYSTEM must be set}"
: "${PACKAGES:?PACKAGES must be set}"

failed=()
while IFS= read -r pkg; do
  [ -z "$pkg" ] && continue
  if [ "$(nix eval --json ".#$pkg.meta.available" 2>/dev/null || echo true)" = "false" ]; then
    echo "::notice::⊘ skipping $pkg (unsupported on $SYSTEM)"
    continue
  fi
  echo "::group::gvpkgs-build $pkg ($SYSTEM)"
  if nix build --no-link -L ".#$pkg"; then
    echo "::notice::✓ $pkg built"
  else
    echo "::error::✗ $pkg failed"
    failed+=("$pkg")
  fi
  echo "::endgroup::"
done <<< "$PACKAGES"

if [ ${#failed[@]} -ne 0 ]; then
  echo "::error::Failed packages on $SYSTEM: ${failed[*]}"
  exit 1
fi
echo "All gvpkgs packages built successfully on $SYSTEM"
