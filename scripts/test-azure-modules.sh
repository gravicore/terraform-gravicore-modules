#!/usr/bin/env bash
# Validates and tests every Azure module written for azurerm 5.x (modules whose versions.tf requires ">= 5.").
# Usage: scripts/test-azure-modules.sh [module ...]   (default: all of them)
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
export TF_PLUGIN_CACHE_DIR="${TF_PLUGIN_CACHE_DIR:-$HOME/.terraform.d/plugin-cache}"
mkdir -p "$TF_PLUGIN_CACHE_DIR"

if [ "$#" -gt 0 ]; then
  modules=("$@")
else
  mapfile -t modules < <(grep -l 'version = ">= 5\.' "$root"/azure/*/versions.tf | xargs -n1 dirname | xargs -n1 basename | sort)
  for e in "$root"/azure/examples/*/; do modules+=("examples/$(basename "$e")"); done
fi

python3 "$root/scripts/check-twin-blocks.py" || exit 1

failed=()
for m in "${modules[@]}"; do
  dir="$root/azure/$m"
  echo "::group::azure/$m"
  if terraform -chdir="$dir" init -backend=false -input=false -no-color >/dev/null &&
    terraform -chdir="$dir" validate -no-color &&
    { [ ! -d "$dir/tests" ] || terraform -chdir="$dir" test -no-color; }; then
    echo "azure/$m: ok"
  else
    failed+=("$m")
  fi
  rm -rf "$dir/.terraform" "$dir/.terraform.lock.hcl"
  echo "::endgroup::"
done

if [ "${#failed[@]}" -gt 0 ]; then
  echo "Failed: ${failed[*]}"
  exit 1
fi
