#!/usr/bin/env bash

set -euo pipefail

: "${GITHUB_OUTPUT:?GITHUB_OUTPUT must be set (GitHub Actions provides this)}"

pkgs=$(find pkgs -mindepth 2 -maxdepth 2 -name package.nix \
         | sed -e 's|^pkgs/||' -e 's|/package.nix$||' \
         | sort)

if [ -z "$pkgs" ]; then
  echo "No packages found under pkgs/" >&2
  exit 1
fi

{
  echo "packages<<PKGS_EOF"
  echo "$pkgs"
  echo "PKGS_EOF"
} >> "$GITHUB_OUTPUT"

echo "Discovered packages:"
echo "$pkgs"
