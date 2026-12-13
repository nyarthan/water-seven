# Bootstrap `baratie`

Use this guide on the personally owned Mac, not the [test VM](mini-sunny-utm.md).
Bootstrap changes the running system. It does not install or roll back macOS.

## Before activating

1. Complete Setup Assistant with the administrator account `jannis`. Enable
   FileVault and store its recovery key outside the repository. Confirm
   `fdesetup status` reports that FileVault is on.
2. Install Apple's Command Line Tools if Git requests them. Put the reviewed
   checkout at `~/Projects/water-seven`. Use a clean `main` branch and verify
   the local revision before deploying it.
3. Sign into the App Store for the P-touch Editor request. Other sign-ins,
   Git identities, and browser pairing are separate from bootstrap.
4. Review the [application inventory](../../modules/features/applications/inventory.nix)
   and the [Homebrew settings](../../modules/platforms/darwin.nix). Activation
   uninstalls unlisted Homebrew packages. If adopting an existing installation,
   first review [application migration](../migrations/baratie-app-migration.md)
   and [tool cleanup](../migrations/baratie-tool-cleanup.md). Do not replay old
   removal steps on a configured Mac.

## Build and activate

From the checkout, when Nix is already installed, validate without activation:

```console
scripts/check.sh
nix-build -A checks.host-baratie --no-out-link
```

When ready to apply the selected revision, use **one** of these entry points:

- Without Nix: `./install baratie` installs Nix and continues into bootstrap.
- With Nix: `"$(nix-build -A packages.bootstrap --no-out-link)/bin/bootstrap" baratie`.

Bootstrap sets the system generation, activates nix-darwin and Home Manager,
and prints manual follow-up steps. Review any installer or permission prompts
before approving them.

## Check the result

- Log out and back in if prompted. Confirm `scutil --get HostName` reports
  `baratie` and a new terminal starts the managed shell and tmux.
- Follow the printed instructions for AeroSpace, Raycast, Mos, and the Slack
  and Helium configuration profiles. Set Helium as the default browser.
- Verify the live settings:

  ```console
  verify-slack-update-policy
  verify-helium-policy
  ./scripts/check-darwin-default-browser.sh
  ```

For optional integrations, see the [Pi guide](../../native/pi/README.md).
