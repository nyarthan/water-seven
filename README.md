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

## Routine updates

On an already configured machine, run as `jannis` from the checkout used by
native applications:

```console
cd ~/Projects/water-seven
water-seven-switch --dry-run
water-seven-switch
```

If the active generation predates this command, use
`"$(nix-build -A packages.switch --no-out-link)/bin/water-seven-switch"`
with the same arguments. Do not run it with `sudo`.

The command detects the local host, checks a snapshot of the current commit,
builds the host with its Git revision, and shows the Nix closure diff. It
does not fetch Git updates, check CI, select another host, or run the installer.
Use a clean `main` checkout. To deliberately use another clean branch or a
detached HEAD, add `--allow-non-main`. NixOS bootstrap leaves HEAD detached:
review `git status` and the local `main` revision before changing branches.
Native applications may read the checkout immediately, even before a switch.

Preview never requests sudo. An unchanged generation needs no activation.
Otherwise, review the diff and type **yes** to switch. A closure diff cannot
describe all activation effects; in particular, macOS removes unlisted
Homebrew packages. On [`striker`](docs/bootstrap/striker.md), confirm company
approval for the software inventory before deploying.

A failed check or build leaves the system profile untouched. If activation
itself fails, the profile may have advanced and changes may be partial.
Compare `/run/current-system` and `/nix/var/nix/profiles/system` with the
printed paths before taking recovery action. The command refuses to switch
if those paths disagree; it does not automatically roll back Git or Nix.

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

Local conversation history should survive at least six calendar months. On
activation, Home Manager raises Claude Code’s `cleanupPeriodDays` to at least
185 without replacing unrelated user settings. Pi’s subagent artifacts, fork
copies, and background run records use the same 185-day window. Ordinary Pi
and OpenCode sessions have no configured age limit. This does not back up
sessions, change provider retention, or enable logging for ephemeral runs.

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
