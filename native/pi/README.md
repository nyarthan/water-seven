# Pi resources

Pi-specific configuration lives here; shared agent policy, skills, and context live in [`../agents/`](../agents/).

Home Manager deploys `settings.json`, `keybindings.json`, `agents/`, `extensions/`, and `themes/` from this directory into `~/.pi/agent`. It generates the shared `mcp.json` from [`modules/features/development/pi.nix`](../../modules/features/development/pi.nix) and deploys the shared global policy as `AGENTS.md`. These resources are declarative and read-only after activation. Change them in Water Seven and rebuild rather than saving persistent changes through Pi's interactive configuration screens.

Pi continues to own mutable runtime state such as authentication, MCP OAuth tokens, sessions, project trust decisions, model metadata, caches, and package downloads.

## Code review

`/review` (optionally followed by a target and preferences, for example `/review my uncommitted changes, include new tests`) loads the shared [review skill](../agents/skills/review/SKILL.md). It batches unresolved questions and permission requests, then proceeds without a confirmation step. It reads relevant references and presents a shared handoff with the exact comparison or local change layers, path scope, review mode, feedback preferences, and cited brief. Local reviews assume the index and working tree stay stable; no snapshot is created. After the handoff, Pi runs focused passes with the Water Seven [`reviewer`](agents/reviewer.md) agent, verifies candidates in the parent or with fresh subagents, and reports in chat. For PRs and documentation changes, a separate **Claims** reviewer checks the title, description and changed documentation against the implementation. It distinguishes contradictions from claims that lack evidence. Each finding explains whether the change introduced it and whether it was reproduced locally, with steps and results when run. Only self-reviews include pre-existing defects, and only when fixing them belongs in the same change. Ask for **preparation only** to stop at the handoff. Home Manager deploys the [command template](prompts/review.md) without replacing the rest of the prompts directory.

Water Seven’s `reviewer` replaces the bundled agent of the same name. It uses Bash and Pi’s file tools for read-only inspection, with codemode to batch reads and filter output. This does not grant MCP tools or nested delegation. Read-only is a task instruction, not a sandbox. Review evidence comes from local Git. A clean checkout at the exact head is reused; otherwise, Pi asks for any missing permission to fetch or prepare a temporary detached worktree without switching the user’s checkout. GitHub supplies PR metadata, not reviewed source. If the pinned revisions cannot be checked out, report incomplete coverage.

## Update a PR

`/update-pr` rebases your current branch’s open PR onto the latest `origin/main`. If the PR belongs to a linear stack, it rebases the entire stack bottom-up instead. Select a different PR with a number (`/update-pr #123`), URL or branch. The [command](prompts/update-pr.md) invokes the [update-pr skill](../agents/skills/update-pr/SKILL.md) explicitly.

**This can rewrite history, push and edit PR titles and descriptions without a confirmation step.** It resolves conflicts, commits necessary adaptations and verifies each PR’s original goal before pushing changed heads with explicit leases, atomically for multiple heads. It corrects stale titles and descriptions against each PR’s verified changes, even when no push is needed. Branching stacks aren't supported. Use `--only` to rebase just the selected PR onto its immediate base, or `--no-push` to keep all changes local and preview PR text edits. The options combine: `/update-pr #123 --only --no-push`.

## Rex

The `rex-context` extension adapts Rex's session-start hook for Pi. When `REX_BLOCK` is set, it runs the installed Rex CLI once per session and adds its terminal context to a dedicated system-prompt section. Automatic session naming remains disabled; the shared `rex` skill supplies the full command guide on demand.

Outside Rex, it runs no command and adds no context. Missing, failing, or unresponsive Rex commands are ignored, with a five-second timeout. Context is refreshed on session startup and replacement rather than carried over from a previous terminal.

Only Pi itself reports terminal program status. Subagent runs stay visible in Pi’s widget and FleetView, but do not send status to Rex or other terminals.

## Subagents

[`pi-subagents`](https://github.com/nicobailon/pi-subagents) is pinned in `package.json` to upstream commit [`bee7e4b`](https://github.com/nicobailon/pi-subagents/commit/bee7e4b9e30f787282a0a95d39ea52ba4464bc4c) for its unreleased codemode support. It is loaded from the Nix-packaged `node_modules` tree alongside `pi-fff`; no separate `pi install` is needed. Return to a pinned npm release once that support is published. The pnpm patch from [upstream PR #3489](https://github.com/nicobailon/pi-subagents/pull/3489) makes scoped MCP tools wait for their selected servers on Pi 1.10. Drop the patch when the pinned version includes the fix.

The new `subagent` tool is callable directly or through `tools.subagent(...)` in codemode. Its first call returns the guide; `subagents_enable` and the old bundled `pi-subagents` skill are gone. Codemode launches run asynchronously, and blocking waits or operations requiring interactive confirmation must be called directly.

All 13 built-in agent names from the pinned commit are managed in [`agents/`](agents/) and deployed as user agents in `~/.pi/agent/agents/`, shadowing the bundled definitions. Seven are byte-for-byte copies, three have formatting-only changes, and `reviewer` is a Water Seven replacement. `researcher` and `evidence-auditor` use native TinyFish MCP search/fetch and direct source inspection instead of the upstream web-tool package. They default to background execution and do not receive Browse or other MCP tools. The auditor remains read-only. Source hashes and local adaptations are recorded in [`agents/SOURCES.json`](agents/SOURCES.json), with the upstream license alongside the files. Review upstream changes explicitly when updating the package; project agent definitions can still override these user agents.

The subagent guide is generated upstream from discovered agent definitions, not maintained as a separate roster here. `subagents.agentExcludeDirs` excludes `~/.agents/skills-bkp`: otherwise upstream's recursive `~/.agents/` scan mistakes that old skill backup for live agents, advertising retired Workmux and other profiles. The backup remains untouched; managed agents and intentional user/project definitions remain discoverable.

Fresh agents inherit both repository instructions and the shared global `AGENTS.md` through `subagents.defaultInheritGlobalContext`. This propagates our authorization and privacy policy without copying it into every prompt; it does not enable skill inheritance, add tools, or create a sandbox. Forked agents already inherit the parent system prompt. The external CLI profiles retain their upstream runner contracts and prerequisites; copying a profile does not install or authenticate its CLI.

Display preferences are managed in [`extensions/subagent/config.json`](extensions/subagent/config.json): chat results use static summary rows, while the unfolded async widget shows one row per run and FleetView remains below the input. Summary results do not expand with Ctrl+O; `/subagents-fleet` still opens the detailed inspector. These settings are deployed read-only with the other extensions; change them here and rebuild, then restart Pi.

After rebuilding and restarting Pi, ask “Use reviewer to review this diff” or run `/subagents-doctor` to check the setup. Delegation uses additional model requests. Subagent run state remains mutable Pi runtime state, not a declarative resource.

## OpenAI accounts

The `codex-accounts` extension exposes the built-in `openai-codex` provider as **OpenAI Codex (Personal)** and adds an independent `openai-codex-work` provider as **OpenAI Codex (Work)**. Their OAuth credentials remain separate entries in Pi's mutable `auth.json`.

Use `/login` to configure either provider. The existing `openai-codex` credential remains the personal credential, so only **OpenAI Codex (Work)** normally requires a new login.

Pi selects the work provider anywhere below `~/Projects/bettermarks` and the personal provider everywhere else. Override that behavior with either:

- `/codex-account` during a session (or `/codex-account personal|work|auto`), or
- `pi --codex-account ask|personal|work|auto` at startup.

The footer includes `[personal]` or `[work]` beside Codex models so the active subscription is visible. GPT‑6.3 Astra is the default on both accounts. GPT‑6.2 Sol remains available.

## Codemode and MCP

Codemode and `tool_search` are enabled together. Built-in tools remain available as ordinary tool calls. MCP servers use `codemode` exposure: discover their tools with `api()` inside codemode and call them from scripts. Filter or aggregate large MCP responses before returning them to the model.

Every workstation receives the same MCP definitions, including the Bettermarks Cloudflare MCP Portal, Browse, and TinyFish. Leave test VMs signed out and unpaired; the following authentication instructions are only for authorized sessions. Prefer the portal for work services it manages, including Jira, Confluence, and GitHub. There are no duplicate direct Atlassian or GitHub MCP entries. The company portal is for work data; `gh` remains available for operations outside the portal, subject to the relevant account and authorization.

After activating the configuration, sign in with Pi:

```console
pi mcp login cloudflare-portal
pi mcp list
```

In the browser, authorize the services you need. If the portal adds a service later, sign out with `pi mcp logout cloudflare-portal` and sign in again. Pi stores OAuth credentials locally, outside Nix.

All workstations also have direct Linear, SonarQube, and Kibana Agent Builder connections. The portal's Elastic Cloud listing does not establish that it provides the same Agent Builder tools. For Linear sign-in, run `pi mcp login linear`.

### Browser, search, and fetch

The `pi-web` feature installs [Browse](https://github.com/anomalyco/browse) **0.1.5** from checksum-pinned upstream native packages. Its Nix wrapper disables automatic CLI updates and selects plain MCP tools, which compose with Pi's codemode without another JavaScript execution layer. Upstream still checks for releases; updating the CLI belongs to Nix. The browser extension updates through the Chrome Web Store.

Browse uses the normal cookies and logins of the browser profile you pair; no incognito mode or separate automation profile is configured. Helium's managed extension policy includes Browse. On macOS, reapprove the updated `/etc/water-seven/profiles/helium-extension-policy.mobileconfig` using the existing Helium policy setup, then restart Helium. The extension's presence does not pair any profile automatically.

After activation:

1. Run `browse pair`. In the desired Helium profile, open **Extensions → Browse → Options → advanced → Pairing code**, enter the printed code, and connect. Pair only the profiles agents should use. `browse pair --list` verifies pairing.
2. Run `pi mcp login tinyfish` and complete TinyFish's browser sign-in. Pi owns the OAuth tokens in its mutable MCP authentication state; no API key or token goes into Nix.
3. Restart Pi and run `pi mcp list` to verify both connections.

Do not run `browse install`, `browse uninstall`, or a global npm installer: Water Seven owns the executable, extension policy, and MCP configuration. Pairing keys, tab state, and extension preferences remain mutable Browse state.

[TinyFish](https://docs.tinyfish.ai/mcp-integration) exposes only `search` and `fetch_content`. All other tools, including future additions, are hidden from Pi's MCP interface; this is not an account-level authorization boundary. Search finds URLs, while fetch extracts full page content. Queries and fetched URLs go to TinyFish, and account limits and billing still apply. Use Browse when interaction or existing browser authentication is needed.

The host checks exercise the deployed Pi SDK and real Browse MCP catalog against isolated runtime directories. TinyFish search/fetch use a loopback fixture; tests verify that other tools cannot be discovered or called, without touching personal browser profiles, using real credentials, or making paid model requests. Both research profiles also run as real background children against a loopback model to verify their MCP tool restrictions and global/project policy inheritance.

### SonarQube token

The Nix configuration contains only a runtime lookup command, not the token.
On NixOS, Pi uses `secret-tool` to look up the Secret Service entry with
attribute `service=water-seven.sonarqube` in GNOME Keyring. On macOS, it uses
the login Keychain:

Create a token at [SonarCloud → Security](https://sonarcloud.io/account/security). In **Keychain Access**, select the **login** keychain and choose **File → New Password Item**:

- **Keychain Item Name:** `water-seven.sonarqube`
- **Account Name:** your SonarCloud username
- **Password:** the user token

After activating the Nix configuration, run `/reload` in Pi. macOS may ask permission for `/usr/bin/security` to access the item. Replace the item's password when rotating the token; no Nix rebuild is needed for token changes. Never put the token in the repository or Nix store.

## Dependency updates

[`packages/pi-coding-agent.nix`](../../packages/pi-coding-agent.nix) temporarily pins a newer Pi release than the shared Nixpkgs input. Keep the Pi API dependencies in `package.json` at the same version; the host checks enforce this. Remove the override when the shared input catches up, rather than maintaining a separate Pi build recipe.

Pi retains upstream transitive dependency pins without downstream security overrides. For Pi 1.10.0, `pnpm audit` reports [Zod 4.4.3](https://github.com/advisories/GHSA-mrhx-c7xc-m3w5) (high) and [minimatch](https://github.com/advisories/GHSA-3924-r96c-gp9w) (low). Recheck these when updating upstream packages.

## Development

The nested TypeScript project exists only for extension development and validation. Run `devenv allow` once in this directory to enable automatic activation through the global Bash hook, then use its tasks:

```console
devenv tasks run pi:format-check
devenv tasks run pi:types
```

Pi supplies its extension API, TUI, and TypeBox modules at runtime. Other runtime dependencies, including Pi's AI provider library and Effect, are declared in `package.json` and packaged with the extensions by Nix; extensions do not depend on a user-managed `~/.pi/agent/node_modules` tree.
