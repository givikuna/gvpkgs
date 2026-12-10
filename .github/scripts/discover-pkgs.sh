#!/usr/bin/env bash

set -uo pipefail

: "${GITHUB_OUTPUT:?GITHUB_OUTPUT must be set (GitHub Actions provides this)}"
: "${STABILITY_FILTER:=testing}"

case "$STABILITY_FILTER" in
  testing|stable|broken|all|all-but-broken) ;;
  *)
    echo "::error::Invalid STABILITY_FILTER: '$STABILITY_FILTER'"
    echo "Valid values: testing, stable, broken, all, all-but-broken"
    exit 1
    ;;
esac

all_pkgs=$(find pkgs -mindepth 2 -maxdepth 2 -name package.nix \
             | sed -e 's|^pkgs/||' -e 's|/package.nix$||' \
             | sort)

if [ -z "$all_pkgs" ]; then
  echo "No packages found under pkgs/" >&2
  exit 1
fi

included=()
excluded=()

for pkg in $all_pkgs; do
  stability=$(nix eval --raw \
                --apply 'p: p.meta.stability or "__missing__"' \
                ".#${pkg}" 2>/dev/null || true)

  if [ -z "$stability" ] || [ "$stability" = "__missing__" ]; then
    echo "::warning::$pkg has no meta.stability; defaulting to 'testing'"
    stability="testing"
  fi

  case "$stability" in
    stable|testing|broken) ;;
    *)
      echo "::warning::$pkg has invalid meta.stability='$stability'; treating as 'testing'"
      stability="testing"
      ;;
  esac

  keep=false
  case "$STABILITY_FILTER" in
    all)             keep=true ;;
    all-but-broken)  [ "$stability" != "broken" ] && keep=true ;;
    *)               [ "$stability" = "$STABILITY_FILTER" ] && keep=true ;;
  esac

  if $keep; then
    included+=("$pkg")
    echo "  ✓ $pkg ($stability)"
  else
    excluded+=("$pkg")
    echo "  ⊘ $pkg ($stability)"
  fi
done

if [ ${#included[@]} -eq 0 ]; then
  echo "::notice::No packages matched stability filter '$STABILITY_FILTER' (excluded: ${#excluded[@]})"
fi

{
  echo "packages<<PKGS_EOF"
  if [ ${#included[@]} -gt 0 ]; then
    printf '%s\n' "${included[@]}"
  fi
  echo "PKGS_EOF"
  echo "count=${#included[@]}"
} >> "$GITHUB_OUTPUT"
