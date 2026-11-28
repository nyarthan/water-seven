#!/usr/bin/env bash
set -euo pipefail

case ${1:-} in
  "") ;;
  --eval-only) ;;
  -h | --help)
    echo "Usage: scripts/check.sh [--eval-only]"
    echo "Evaluate all hosts and checks; build non-host checks on the current system."
    exit 0
    ;;
  *) echo "Usage: scripts/check.sh [--eval-only]" >&2; exit 2 ;;
esac
[[ $# -le 1 ]] || exit 2

repository=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
systems=$(nix eval --raw --file "$repository" systems --apply 'builtins.concatStringsSep " "')
for system in $systems; do
  printf 'Evaluating hosts and checks for %s\n' "$system"
  nix eval --json --file "$repository" --argstr system "$system" checks \
    --apply 'builtins.mapAttrs (_: check: check.drvPath)' >/dev/null
done

if [[ ${1:-} != --eval-only ]]; then
  nix-build "$repository/checks.nix" --no-out-link
fi
