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

A feature contributes deferred modules to `modules.nixos.<feature>`,
`modules.darwin.<feature>`, and/or `modules.homeManager.<feature>`.
Related files may contribute to the same feature, such as desktop configuration
and its UX bindings.

The fleet materializer combines three ordinary modules with integrated Home
Manager, deriving the machine name from the host declaration:

- [`modules/users/jannis.nix`](../modules/users/jannis.nix) declares the one
  managed account and selects the shared applications, tools, and preferences.
  Add a tool to its feature once, not to four host lists. A user selection can
  require OS configuration as well as Home Manager settings.
- [`modules/platforms/`](../modules/platforms/) selects the OS and desktop
  integrations. Features handle platform packaging and architecture limits.
- [`modules/hosts/`](../modules/hosts/) declares each machine's system, deployment
  readiness, hardware, and concrete exceptions. For example, only a Mac with
  an App Store login imports the App Store requests. A fresh VM must activate
  without signing in.

Work/personal switching belongs to applications: shell hooks, Git includes,
browser profiles, and application accounts. Device ownership and credential
authority remain independent of host identity. Both VMs receive the same
software and MCP definitions as the notebooks where supported, but no real
credentials, authenticated sessions, or paired browser profiles by default.

Native application sources live under `native/`; package expressions live
under `packages/`. Files outside `modules/` are not automatically imported.

## Checks

Features contribute a deferred `perSystem` module with `checks.<name>`.
Check definitions and fixtures live beside the feature they exercise.

The `forHosts` helper names checks `<feature>-<host>` and supplies each host on
the requested system as `{ name, host, os, home }`. A check uses finalized host
configuration as its test surface. Configuration itself does not read another
host's finalized configuration. Platform-only checks select their platform
explicitly; there is no alphabetically chosen representative host.

- Feature and platform validators: `modules/features/**/*checks.nix`, `modules/platforms/*checks.nix`
- UX adapter completeness: `modules/ux/checks.nix`
- Fleet shape and host builds: `modules/fleet/checks.nix`
- Bootstrap dispatch, guards, and SSH runtime: `modules/bootstrap/`
- Repository formatting and lint: `modules/meta/checks.nix`

`scripts/check.sh` evaluates all checks, including complete host derivations,
for every supported system and builds the current system's non-host checks.
`checks.nix` exposes that same non-host build set for `nix-build checks.nix`.
Build individual hosts separately on compatible builders. Feature checks use their own native sources and fixtures rather than the whole
checkout, avoiding unrelated invalidation. Source snapshots exclude local
`node_modules`, so checks exercise packaged resources rather than an untracked
local installation.

## Deployment

Bootstrap passes the selected Git revision to evaluation. Darwin builds once,
sets the system generation, and invokes nix-darwin's activation command.
NixOS local installation uses generated Disko scripts and a prebuilt system;
remote installation supplies those closures to nixos-anywhere's
`--store-paths` interface. Destructive confirmation, encryption prompts, clean
checkout requirements, and interactive consent remain in force.

The earlier [Dendritic research](research/dendritic-nix-architecture.md)
is historical rationale, not the current profile or command interface.
