# Configuration architecture

## Dependencies and evaluation

`.tack/pins.toml` declares inputs; `.tack/pins.lock.json` pins their revisions
and hashes. `.tack/default.nix` is Tack's generated resolver. Use the pinned
`tack` in `nix-shell` to inspect or update inputs; do not hand-edit the lock
or resolver. The migration retained existing revisions, excluding the removed
flake-parts dependency.

`default.nix` accepts `system` and an optional deployment `revision`. It uses
Nixpkgs' ordinary module system and `import-tree` to evaluate every Nix file
under `modules/` as a top-level composition module. Flake-parts is not involved.
Tack may evaluate upstream flakes; its pinned 1.0.1 resolver requires Nix's
`flakes` experimental feature for GitHub fetching even though this root is not
a flake.

## Users, platforms, and hosts

Water Seven follows the [Dendritic pattern](https://github.com/mightyiam/dendritic#the-pattern).
One top-level `lib.evalModules` evaluation merges each feature's contributions
into the deferred modules declared in [`modules/meta/schema.nix`](../modules/meta/schema.nix):

| Target | All hosts | NixOS only | macOS only |
| --- | --- | --- | --- |
| Operating system | `modules.system` | `modules.nixos` | `modules.darwin` |
| Home Manager | `modules.home` | `modules.nixosHome` | `modules.darwinHome` |

Add a feature by contributing to the relevant targets in one file. No
registration or import list is needed. For example, a shared CLI tool needs
only a Home Manager contribution:

```nix
{
  modules.home = { pkgs, ... }: {
    home.packages = [ pkgs.jq ];
  };
}
```

For a package without its own configuration, use the existing
[desktop inventory](../modules/features/applications/inventory.nix) or
[development tools](../modules/features/development/workstation-tools.nix).
An integration such as [Slack](../modules/features/applications/slack.nix)
owns both its installation and its policy.

The inner module's `pkgs` comes from the host, not the system running checks.
Multiple files can contribute to one target, as Hyprland and its UX bindings do.
A platform-specific target adds to the shared one; it does not replace it.

- [`modules/users/jannis.nix`](../modules/users/jannis.nix) defines the managed
  account, login shell, and Home Manager defaults.
- [`modules/platforms/`](../modules/platforms/) contributes OS integration and
  platform-specific Home Manager settings.
- [`modules/hosts/`](../modules/hosts/) declares each machine's Nix system,
  deployment readiness, hardware, and concrete exceptions. For example, App
  Store requests require a signed-in Mac and must not block VM activation.

[`modules/fleet/configurations.nix`](../modules/fleet/configurations.nix)
builds each host from its system and home targets plus its local `os` module.
The inventory key supplies the hostname; the Nix system determines the platform.
The [NixOS storage feature](../modules/features/system/storage.nix) defines
the shared boot and encrypted disk layout. Each NixOS host must explicitly
declare its installation device. There is no default disk.

Work/personal switching belongs to applications: shell hooks, Git includes,
browser profiles, and application accounts. Device ownership and credential
authority remain independent of host identity. Both VMs receive the same
software and MCP definitions as the notebooks where supported, but no real
credentials, authenticated sessions, or paired browser profiles by default.

Native application sources live under `native/`; package expressions live
under `packages/`. Files outside `modules/` are not automatically imported.

## Checks

Features contribute `checks` and `packages` directly to the top-level
configuration for the requested `system`. Check definitions and fixtures live
beside the feature they exercise.

The `forHosts` helper names checks `<feature>-<host>` and supplies each host on
the requested system as `{ name, host, os, home, build }`. A check uses finalized host
configuration as its test surface. Configuration itself does not read another
host's finalized configuration. Platform-only checks select their platform
explicitly; there is no alphabetically chosen representative host.

- Feature and platform validators: `modules/features/**/*checks.nix`, `modules/platforms/*checks.nix`
- UX adapter completeness: `modules/ux/checks.nix`
- Fleet shape and host builds: `modules/fleet/checks.nix`
- Bootstrap dispatch, guards, and SSH runtime: `modules/bootstrap/`
- Local generation selection, preview, and mocked activation: `modules/switch/`
- Repository formatting and lint: `modules/meta/checks.nix`

`scripts/check.sh` evaluates all checks, including complete host derivations,
for every supported system and builds the current system's non-host checks.
`checks.nix` exposes that same non-host build set for `nix-build checks.nix`.
Build individual hosts separately on compatible builders. Feature checks use
their own native sources and fixtures rather than the whole
checkout, avoiding unrelated invalidation. Source snapshots exclude local
`node_modules`, so checks exercise packaged resources rather than an untracked
local installation.

## Deployment

For [routine updates](../README.md#routine-updates), `water-seven-switch`
checks and builds a Git archive of the local HEAD. The live checkout stays
in place for native applications. The command keeps the reviewed system
rooted until it finishes. It sets the profile to that exact store path and
uses `darwin-rebuild activate` or the NixOS `switch-to-configuration switch`
entry point, then verifies the active system, profile, and hostname.
It has no installation path.

The bootstrap package gets its host platforms and deployment allowlist from
the fleet. The selected revision must also mark the host ready on the same
platform. Bootstrap reads the account and projects directory from that revision,
and gets the install disk and checkout owner from the evaluated NixOS host.
The pre-Nix macOS `install` script keeps an explicit administrator and host
guard because it must reject the wrong machine before installing Nix.

Bootstrap passes the selected Git revision to evaluation. Darwin builds once,
sets the system generation, and invokes nix-darwin's activation command.
NixOS local installation uses generated Disko scripts and a prebuilt system;
remote installation supplies those closures to nixos-anywhere's
`--store-paths` interface. Destructive confirmation, encryption prompts, clean
checkout requirements, and interactive consent remain in force.

The earlier [Dendritic research](research/dendritic-nix-architecture.md)
is historical rationale, not the current profile or command interface.
