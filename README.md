# Water Seven

Declarative workstation configuration for a mixed-ownership fleet:

- `mini-merry` — `aarch64-linux` NixOS test VM
- `mini-sunny` — `aarch64-darwin` macOS test VM
- `baratie` — `aarch64-darwin` personal notebook
- `striker` — `x86_64-linux` company-owned notebook

See [DESIGN.md](DESIGN.md) for intended behavior and
[docs/architecture.md](docs/architecture.md) for composition and checks.

## Repository architecture

Tack owns dependency declarations and locks in `.tack/`. `default.nix`
evaluates one Dendritic module tree. [Features](modules/features/) contribute
directly to the shared environment for all four machines, including both VMs.
[`modules/users/jannis.nix`](modules/users/jannis.nix) defines the managed account,
[`modules/platforms/`](modules/platforms/) integrates NixOS and nix-darwin, and
[`modules/hosts/`](modules/hosts/) describes hardware and local exceptions.
Applications own account and context switching. No sign-ins or credentials
are copied to VMs.

Feature checks live beside their configuration and run against every applicable
host. Central checks cover only repository-wide concerns.

## Agent configuration

Harness-neutral policy, skills, and context live under [`native/agents/`](native/agents/).
Pi-specific settings, extensions, and themes live under [`native/pi/`](native/pi/).
Home Manager deploys both collections while leaving credentials, sessions,
trust decisions, and caches under their runtime owners.

## Development

```console
nix-shell
treefmt
scripts/check.sh
nix-build -A checks.host-baratie --no-out-link
nix-build -A checks.host-mini-sunny --no-out-link
tack look
tack update <input>
```

`scripts/check.sh` evaluates every host and check on all supported systems,
then builds non-host checks on the current system. Use `--eval-only` to skip
builds. Host builds require a compatible native runner or builder.

There is no root flake or flake lock. The pinned Tack 1.0.1 resolver still
requires Nix's `flakes` experimental feature for its GitHub `fetchTree` calls;
Water Seven and `install` enable it. Dependencies may themselves be flakes.

For activation, use a clean checkout and the guided bootstrap:

```console
"$(nix-build -A packages.bootstrap --no-out-link)/bin/bootstrap" <host>
```

See [`docs/bootstrap/`](docs/bootstrap/) for platform-specific preparation.
