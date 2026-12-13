# `baratie` mutable tool cleanup

> **One-time migration record.** For current setup, use the [`baratie` guide](../bootstrap/baratie.md).
> Paths and retirement decisions below describe the old installation. Do not
> treat them as a removal list for a configured Mac.

Use this checklist only after [the application and service migration](baratie-app-migration.md) has prepared `baratie` for Water Seven activation and the replacement or retirement decisions have been verified. The paths below were inventoried from metadata only; none of the unmanaged executables need to be run to complete the inventory.

## Verify the host's replacements

After activation, start a new login shell and confirm that Linearis and Pi resolve through the Home Manager generation rather than `~/.npm-packages/bin`:

```bash
type -a linear linearis pi bws claude opencode rtk
linear --version
linearis --version
pi --version
```

Water Seven declares Linearis and Pi on `baratie`. Pi and OpenCode come from the shared unstable Nixpkgs input. Their mutable authentication and user state remain outside the Nix store; in particular, `~/.linearis/token` must not enter public configuration.

## Verify shared development tools

BWS, Claude Code, OpenCode, and RTK are now part of the shared environment. Check the Home Manager replacements locally before removing old executable installations. Headroom and TokenTracker remain retired. This does not authorize deleting credential or application state; review that state separately under company policy.

Do not add `~/.npm-packages/bin` or `~/.local/bin` to the managed `PATH` on either host.

## Remove replaced and retired installs

Once the relevant checks pass:

- Remove the global npm installs of `linearis` and `@earendil-works/pi-coding-agent` from `baratie`; their shared replacements are Nix-owned. Preserve `~/.linearis/token`.
- Remove the global npm install of `@anthropic-ai/claude-code` after verifying the Nix-owned replacement on `baratie`.
- Remove the global npm install of `opencode-ai` after verifying the Nix-owned OpenCode replacement on `baratie`.
- Remove the retired global npm install of `tokentracker-cli`; no replacement is required.
- Remove the rejected global npm installs `ccstatusline` and `eas-cli`.
- Remove `@opencode-ai/cli` if its legacy `lildax` command is no longer needed.
- Remove the retired uv tool `headroom-ai`; no replacement is required.
- Remove the standalone files or links `~/.local/bin/bws`, `~/.local/bin/claude`, and `~/.local/bin/tokensave` after checking the replacements or confirming retirement. Remove `~/.local/share/claude/versions` only after confirming it contains executable versions rather than user configuration.
- Remove the dangling `~/.local/bin/awslocal` and `~/.local/bin/awslocal.bat` links.
- Confirm `~/.config/mise/config.toml` is Home Manager-owned and its global `[tools]` table is empty. The old global ACLI and Aube declarations and the Homebrew Repomix and RTK formulae have no continuity requirement and may be removed during activation.

Preserve application data and configuration while removing executable installations. In particular, this checklist does not authorize deletion of `~/.claude`, TokenTracker runtime data, or Headroom runtime data. Review whether that state is still required before transferring or deleting it; work credential material follows company policy and must not be copied into personal recovery storage.

## Completed pre-activation cleanup

The standalone `nixd` Nix profile entry was removed after a headless test confirmed that Water Seven Neovim attaches its bundled `nil` server to this repository. The still-active Tendril Neovim independently bundles its own `nixd`, so removing the redundant profile entry did not interrupt the current editor.

The rejected global npm packages `ccstatusline` and `eas-cli` and the dangling `~/.local/bin/awslocal{,.bat}` links were also removed. No application or credential state was deleted.

The private Git identity was copied locally from the effective Tendril identity into mode-0600 `~/.config/git/identity`; no identity values entered Water Seven. The differing Atuin and Git-ignore files were preserved as adjacent `.before-water-seven` backups and replaced with their candidate contents so Home Manager will not fail after Homebrew activation. Atuin retains `enter_accept = true`; the old Claude-specific global ignore pattern was intentionally not migrated.

## Atlassian MCP migration

Water Seven replaces the TWG executable and scheduled upkeep job with the Bettermarks Cloudflare MCP Portal. After activation, authenticate interactively and verify the connection:

```bash
pi mcp login cloudflare-portal
pi mcp list
```

Only after the MCP workflow succeeds, remove TWG's declaration from `~/mise.toml`, uninstall Mise-managed TWG versions, and remove any obsolete `com.atlassian.twg.upkeep` job left by an older generation. Preserve `~/.config/twg` until its mutable state is confirmed unnecessary; migration does not authorize deleting credential or application state.

Preserve unrelated Mise installation caches through initial activation; prune only after representative project-owned toolchains have been exercised. The npm prefix can be removed only after every remaining package is either migrated or explicitly rejected.
