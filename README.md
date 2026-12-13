# Water Seven

Declarative workstation configuration for a mixed-ownership fleet:

| Host and setup guide | System | Machine |
| --- | --- | --- |
| [`mini-merry`](docs/bootstrap/mini-merry-utm.md) | `aarch64-linux` | NixOS test VM |
| [`mini-sunny`](docs/bootstrap/mini-sunny-utm.md) | `aarch64-darwin` | macOS test VM |
| [`baratie`](docs/bootstrap/baratie.md) | `aarch64-darwin` | Personal notebook |
| [`striker`](docs/bootstrap/striker.md) | `x86_64-linux` | Company-owned notebook |

## Setup and safety

Start with the guide for the target machine above. Bootstrap requires a clean
checkout on `main` by default. It uses the local revision, not the latest remote
commit, and does not check CI status.

- **macOS:** bootstrap builds and activates the system on the current Mac.
  Review Homebrew changes first: activation uninstalls unlisted packages.
- **NixOS:** bootstrap is an **installer**, not an update command. It can erase
  the target disk. Use it only from an installer environment or against a
  remote installer over SSH.

To check a configuration without deploying it, use the commands below.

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

## Documentation

- [Architecture and checks](docs/architecture.md) describes the implementation.
- [Terminology](CONTEXT.md) and [design](DESIGN.md) describe the model and intended behavior, including work not yet implemented.
- [Architecture decisions](docs/adr/) record accepted trade-offs.
- [Migration notes](docs/migrations/) cover one-time transitions, not routine setup.
- [Research](docs/research/) records evidence and alternatives. It is not installation guidance.
