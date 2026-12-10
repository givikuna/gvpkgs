#!/usr/bin/env bash

set -uo pipefail

: "${SYSTEM:?SYSTEM must be set}"
: "${PACKAGES:=}"
: "${ALLOW_BROKEN:=false}"

failed=()
built=()
skipped_broken=()
broken_failed=()

while IFS= read -r pkg; do
  [ -z "$pkg" ] && continue

  stability=$(nix eval --raw \
                --apply 'p: p.meta.stability or "testing"' \
                ".#${pkg}" 2>/dev/null || true)
  [ -z "$stability" ] && stability="testing"

  if [ "$(nix eval --json ".#$pkg.meta.available" 2>/dev/null || echo true)" = "false" ]; then
    echo "::notice::⊘ skipping $pkg (unsupported on $SYSTEM)"
    continue
  fi

  if [ "$stability" = "broken" ] && [ "$ALLOW_BROKEN" != "true" ]; then
    echo "::notice::⊘ skipping $pkg (broken)"
    skipped_broken+=("$pkg")
    continue
  fi

  echo "::group::gvpkgs-build $pkg ($SYSTEM, stability=$stability)"
  if nix build --no-link -L ".#$pkg"; then
    echo "::notice::✓ $pkg built"
    built+=("$pkg")
  else
    if [ "$stability" = "broken" ]; then
      echo "::warning::✗ $pkg (broken) failed; tolerated"
      broken_failed+=("$pkg")
    else
      echo "::error::✗ $pkg failed"
      failed+=("$pkg")
    fi
  fi
  echo "::endgroup::"
done <<< "$PACKAGES"

echo ""
echo "Summary on $SYSTEM:"
echo "  built:           ${#built[@]}"
echo "  failed:          ${#failed[@]}"
echo "  skipped (broken):${#skipped_broken[@]}"
echo "  broken failed:   ${#broken_failed[@]}"

if [ ${#failed[@]} -ne 0 ]; then
  echo "::error::Failed packages on $SYSTEM: ${failed[*]}"
  exit 1
fi
echo "All gvpkgs packages built successfully on $SYSTEM"
