#!/usr/bin/env bash
set -euo pipefail

fail() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

dry_run=false
allow_non_main=false
for arg in "$@"; do
  case $arg in
    --dry-run) dry_run=true ;;
    --allow-non-main) allow_non_main=true ;;
    -h|--help)
      printf '%s\n' 'Usage: water-seven-switch [--dry-run] [--allow-non-main]' \
        'Check and build the current host from the clean Water Seven checkout.' \
        '--dry-run         Show the generation diff without activating.' \
        '--allow-non-main  Allow the checked-out commit on a branch or detached HEAD.'
      exit 0 ;;
    *) fail "unexpected argument: $arg" ;;
  esac
done

[[ $(id -un) == "$WATER_SEVEN_ACCOUNT" ]] || fail "run as $WATER_SEVEN_ACCOUNT, not as root"
repository=$(git rev-parse --show-toplevel) || fail "run from the Water Seven checkout"
expected="$HOME/$WATER_SEVEN_PROJECTS/water-seven"
[[ $repository == "$expected" ]] || fail "switch requires the checkout used by native applications: $expected"
cd "$repository"
revision=$(git rev-parse --verify HEAD)
branch=$(git branch --show-current)
if ! "$allow_non_main" && [[ $branch != main ]]; then
  fail "switch requires main; use --allow-non-main for the current branch or detached HEAD"
fi

check_checkout() {
  local head current_branch changes
  head=$(git rev-parse --verify HEAD)
  current_branch=$(git branch --show-current)
  changes=$(git status --porcelain --untracked-files=normal)
  [[ $head == "$revision" && $current_branch == "$branch" ]] || fail "checkout changed during switch"
  [[ -z $changes ]] || fail "switch requires a clean Git worktree"
}
check_checkout

case "$(uname -s):$(uname -m)" in
  Darwin:arm64) system=aarch64-darwin ;;
  Linux:aarch64) system=aarch64-linux ;;
  Linux:x86_64) system=x86_64-linux ;;
  *) fail "unsupported local system" ;;
esac
local_host() {
  if [[ $system == *-darwin ]]; then
    scutil --get HostName
  else
    uname -n
  fi
}
host=$(local_host)
[[ $host =~ ^[a-z0-9][a-z0-9-]*$ ]] || fail "invalid local hostname"

# Only committed files may influence the checks or reviewed generation.
tmp=$(mktemp -d)
# Nix source filters reject symlinked ancestors such as /var on macOS.
tmp=$(realpath -e "$tmp")
trap 'rm -rf -- "$tmp"' EXIT
source_dir="$tmp/source"
mkdir "$source_dir"
git archive --format=tar "$revision" | tar -xf - -C "$source_dir"

eval_attr() {
  nix eval --raw --file "$source_dir" --argstr revision "$revision" "$@"
}
target=$(eval_attr "waterSeven.hosts.$host" --apply \
  'host: if host.deploymentReady then host.system else "disabled"') || fail "unknown local host: $host"
[[ $target == "$system" ]] || fail "$host is not deployment-ready for $system"
account=$(eval_attr waterSeven.username)
projects=$(eval_attr waterSeven.projectsDirectory)
[[ $account == "$WATER_SEVEN_ACCOUNT" && $projects == "$WATER_SEVEN_PROJECTS" ]] \
  || fail "changing the managed account or checkout location requires a migration"

profile=/nix/var/nix/profiles/system
current=$(readlink -e /run/current-system) || fail "no active system; switch is not an installer"
check_current() {
  [[ $(local_host) == "$host" ]] || fail "local hostname changed"
  [[ $(readlink -e /run/current-system) == "$current" && $(readlink -e "$profile") == "$current" ]] \
    || fail "running system and system profile must still match the generation being reviewed"
}
check_current
if [[ $system == *-darwin ]]; then
  fdesetup status | grep -q 'FileVault is On' || fail "FileVault must be on"
fi

printf 'Checking %s (%s) at %s [%s]\n' "$host" "$system" "$revision" "${branch:-detached}"
"$source_dir/scripts/check.sh"
check_checkout

# Keep the reviewed closure rooted through activation, without touching ./result.
nix-build "$source_dir" --argstr revision "$revision" -A "checks.host-$host" --out-link "$tmp/system"
candidate=$(readlink -e "$tmp/system")
[[ $candidate =~ ^/nix/store/[a-z0-9]{32}-[^/]+$ ]] || fail "expected a system closure in the Nix store"
if [[ $system == *-darwin ]]; then
  [[ -x $candidate/sw/bin/darwin-rebuild && -x $candidate/activate ]] || fail "invalid Darwin system"
else
  [[ -f $candidate/nixos-version && -x $candidate/bin/switch-to-configuration ]] || fail "invalid NixOS system"
fi

check_checkout
check_current
if [[ $current == "$candidate" ]]; then
  echo "Already running this generation."
  exit 0
fi
printf 'Current:   %s\nCandidate: %s\n' "$current" "$candidate"
nix store diff-closures "$current" "$candidate"
if [[ $system == *-darwin ]]; then
  echo "Darwin activation can uninstall unlisted Homebrew packages. The closure diff excludes Homebrew."
fi
if "$dry_run"; then
  echo "Preview complete. No generation was switched."
  exit 0
fi

IFS= read -r -p "Activate this generation on $host? Type yes to continue: " answer || fail "activation cancelled"
[[ $answer == yes ]] || fail "activation cancelled"
sudo -v
check_checkout
check_current

# Both native activation tools consume the exact store path reviewed above.
sudo nix-env -p "$profile" --set "$candidate"
if [[ $system == *-darwin ]]; then
  sudo "$candidate/sw/bin/darwin-rebuild" activate
else
  sudo systemd-run --collect --no-ask-password --pipe --quiet --service-type=exec \
    --unit=nixos-rebuild-switch-to-configuration --setenv=NIXOS_INSTALL_BOOTLOADER=0 \
    "$candidate/bin/switch-to-configuration" switch
fi || fail "activation failed after setting the profile; inspect the running system before retrying (previous: $current)"

[[ $(readlink -e /run/current-system) == "$candidate" && $(readlink -e "$profile") == "$candidate" ]] \
  || fail "activation did not select the reviewed generation"
[[ $(local_host) == "$host" ]] || fail "unexpected hostname after activation"
printf '%s is running %s.\n' "$host" "$revision"
