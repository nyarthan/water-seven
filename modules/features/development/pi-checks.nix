{ lib, ... }:
{
  perSystem =
    {
      pkgs,
      forHosts,
      ...
    }:
    {
      checks = forHosts "pi" (
        {
          name,
          home,
          ...
        }:
        let
          source = lib.cleanSourceWith {
            src = ../../../native/pi;
            filter = path: type: lib.cleanSourceFilter path type && baseNameOf path != "node_modules";
          };
          piSettings = home.home.file.".pi/agent/settings.json".source;
          piKeybindings = home.home.file.".pi/agent/keybindings.json".source;
          piMcp = lib.attrByPath [ ".pi/agent/mcp.json" "source" ] null home.home.file;
          piAgents = home.home.file.".pi/agent/agents".source;
          piExtensions = home.home.file.".pi/agent/extensions".source;
          piNodeModules = home.home.file.".pi/agent/node_modules".source;
          piReviewPrompt = home.home.file.".pi/agent/prompts/review.md".source;
          agentSkills = home.home.file.".agents/skills".source;
          piThemes = home.home.file.".pi/agent/themes".source;
          piPackage = lib.findFirst (
            package: (package.meta.mainProgram or null) == "pi"
          ) null home.home.packages;
          piManifest = builtins.fromJSON (builtins.readFile ../../../native/pi/package.json);
          pinnedPiDependencies = lib.filterAttrs (name: _: lib.hasPrefix "@earendil-works/pi-" name);
          pinnedPiDependencyVersions =
            lib.attrValues (pinnedPiDependencies (piManifest.dependencies or { }))
            ++ lib.attrValues (pinnedPiDependencies (piManifest.devDependencies or { }));
          mcpServers = home.waterSeven.pi.mcpServers;
          mcpServerNames = lib.attrNames mcpServers;
          browsePackage = lib.findFirst (
            package: (package.meta.mainProgram or null) == "browse"
          ) null home.home.packages;
          hasWebTools = builtins.elem name [
            "baratie"
            "striker"
          ];
        in
        assert lib.assertMsg (
          pinnedPiDependencyVersions != [ ]
          && lib.all (version: version == piPackage.version) pinnedPiDependencyVersions
        ) "Pi resource dependencies must match pi-coding-agent ${piPackage.version}";
        assert lib.assertMsg (
          builtins.match "github:nicobailon/pi-subagents#[0-9a-f]{40}" piManifest.dependencies.pi-subagents
          != null
        ) "Unreleased pi-subagents must be pinned to an immutable upstream commit";
        assert lib.assertMsg (
          piPackage != null && lib.versionAtLeast (piPackage.version or "0") "1.4.0"
        ) "Shared workstations must provide Pi 1.4.0 or newer";
        assert lib.assertMsg (
          mcpServerNames == (
            if name == "baratie" then
              [
                "browse"
                "cloudflare-portal"
                "kibana"
                "linear"
                "sonarqube"
                "tinyfish"
              ]
            else if name == "striker" then
              [
                "browse"
                "cloudflare-portal"
                "tinyfish"
              ]
            else
              [ ]
          )
        ) "Pi MCP servers must match explicit host selections without exposing credentials to test hosts";
        assert lib.assertMsg (
          (browsePackage != null) == hasWebTools
          && (
            !hasWebTools
            || (
              mcpServers.browse.command == lib.getExe browsePackage
              && mcpServers.browse.args == [ "mcp" ]
              && mcpServers.tinyfish.url == "https://agent.tinyfish.ai/mcp"
              && !(mcpServers.tinyfish ? headers)
              &&
                mcpServers.tinyfish.toolExposure == {
                  "*" = "hidden";
                  search = "codemode";
                  fetch_content = "codemode";
                }
            )
          )
        ) "Pi web tools must use Nix-managed Browse and only expose TinyFish search and fetch";
        assert lib.assertMsg (lib.all (
          package: lib.getName package != "twg"
        ) home.home.packages) "Pi must not reinstall the retired Atlassian TWG package";

        assert lib.assertMsg (
          home.home.file ? ".pi/agent/settings.json"
          && home.home.file ? ".pi/agent/agents"
          && home.home.file ? ".pi/agent/extensions"
          && home.home.file ? ".pi/agent/node_modules"
          && ((home.home.file ? ".pi/agent/mcp.json") == (mcpServerNames != [ ]))
        ) "Pi must deploy its resources and only declare MCP configuration on opted-in hosts";

        pkgs.runCommand "water-seven-pi-${name}"
          {
            nativeBuildInputs = [
              pkgs.git
              pkgs.jq
              pkgs.nodejs_24
              piPackage
              home.programs.mise.package
            ];
            inherit source;
          }
          ''
            test "$(jq -r .lastChangelogVersion ${piSettings})" = "${piPackage.version}"
            test "$(jq -r .theme ${piSettings})" = vesper
            test "$(jq -r '."$schema"' ${piSettings})" = https://pi.dev/schemas/settings.schema.json
            test "$(jq -r '."$schema"' ${piKeybindings})" = https://pi.dev/schemas/keybindings.schema.json
            test "$(jq -r '."$schema"' ${piThemes}/vesper.json)" = https://pi.dev/schemas/theme.schema.json
            jq -e '.defaultProvider == "openai-codex" and .defaultModel == "gpt-6.2-sol"' ${piSettings} >/dev/null
            jq -e '.enabledModels == ["openai-codex/gpt-6.3-astra", "openai-codex/gpt-6.2-sol", "openai-codex/gpt-6.1-terra", "openai-codex-work/gpt-6.3-astra", "openai-codex-work/gpt-6.2-sol", "openai-codex-work/gpt-6.1-terra"]' ${piSettings} >/dev/null
            jq -e '.packages == ["node_modules/@ff-labs/pi-fff", "node_modules/pi-subagents"]' ${piSettings} >/dev/null
            jq -e '.defaultTools == ["+codemode", "+tool_search"]' ${piSettings} >/dev/null
            jq -e '.subagents.defaultInheritGlobalContext == true' ${piSettings} >/dev/null
            jq -e '.subagents.agentExcludeDirs == ["~/.agents/skills-bkp"]' ${piSettings} >/dev/null
            diff -r "$source/agents" ${piAgents}
            jq -e '.codemode == {"inlineBudget": 1500, "mode": "on"}' ${piSettings} >/dev/null
            ${lib.optionalString (piMcp != null) ''
              jq -e '.mcpServers | type == "object" and length > 0' ${piMcp} >/dev/null
              jq -e '[.mcpServers[].exposure] | all(. == "codemode")' ${piMcp} >/dev/null
              jq -e '.mcpServers."cloudflare-portal" | .url == "https://mcp-portal.bettermarks.com/mcp" and ((has("headers") or has("auth") or has("oauth")) | not)' ${piMcp} >/dev/null
              jq -e --arg authorization "!printf 'Bearer '; /usr/bin/security find-generic-password -s water-seven.sonarqube -w" '.mcpServers.sonarqube? | if . == null then true else .headers.Authorization == $authorization and (has("oauth") | not) end' ${piMcp} >/dev/null
            ''}
            grep -F 'from "effect"' ${piExtensions}/ask-user-question.ts
            grep -F 'pi.registerProvider(createCodexProvider("work", providerOptions))' ${piExtensions}/codex-accounts.ts
            test -f ${piNodeModules}/effect/package.json
            test "$(jq -r .version ${piNodeModules}/@ff-labs/pi-fff/package.json)" = 0.11.0
            test -f ${piNodeModules}/@ff-labs/pi-fff/src/index.ts
            jq -e '.pi.extensions == ["./index.ts"]' ${piNodeModules}/pi-subagents/package.json >/dev/null
            test -f ${piNodeModules}/pi-subagents/index.ts
            jq -e '. == {inlineToolDisplay: "summary", fleetView: true, fleetViewPlacement: "belowEditor", asyncWidget: true, asyncWidgetCollapsed: false, asyncWidgetLayout: "rows", programStatus: false}' ${piExtensions}/subagent/config.json >/dev/null

            test ! -e ${piExtensions}/workmux-status.ts
            node --test "${piExtensions}/codex-accounts.test.mjs"
            PI_TEST_SDK_MODULE=${piPackage}/lib/node_modules/pi-monorepo/dist/index.js \
            PI_TEST_CODEX_EXTENSION=${piExtensions}/codex-accounts.ts \
            PI_TEST_SUBAGENT_CHILD_SESSION=${piNodeModules}/pi-subagents/src/runs/shared/child-session.ts \
              node --test ${./pi-codex-child.test.mjs}
            ${lib.optionalString hasWebTools ''
              PI_TEST_SDK_MODULE=${piPackage}/lib/node_modules/pi-monorepo/dist/index.js \
              PI_TEST_MCP_CONFIG=${piMcp} \
              PI_TEST_SETTINGS=${piSettings} \
              PI_TEST_AGENTS_DIR=${piAgents} \
              PI_TEST_SUBAGENTS_EXTENSION=${piNodeModules}/pi-subagents/index.ts \
                node --test ${./pi-web.test.mjs} ${./pi-research-agents.test.mjs}
              test "$(${lib.getExe browsePackage} --version)" = "${browsePackage.version}"
            ''}
            export HOME="$TMPDIR/home"
            export XDG_CONFIG_HOME="$HOME/.config"
            mkdir -p "$HOME/.pi/agent/prompts" "$HOME/.agents"
            ln -s ${agentSkills} "$HOME/.agents/skills"
            ln -s ${piReviewPrompt} "$HOME/.pi/agent/prompts/review.md"
            ln -s ${piAgents} "$HOME/.pi/agent/agents"
            ln -s ${piExtensions} "$HOME/.pi/agent/extensions"
            ln -s ${piKeybindings} "$HOME/.pi/agent/keybindings.json"
            ln -s ${piNodeModules} "$HOME/.pi/agent/node_modules"
            ln -s ${piThemes} "$HOME/.pi/agent/themes"
            cp ${piSettings} "$HOME/.pi/agent/settings.json"

            mkdir -p "$TMPDIR/mise-project/bin" "$TMPDIR/no-mise-project"
            printf '%s\n' '[env]' 'PI_MISE_TEST = "active"' '_.path = ["./bin"]' > "$TMPDIR/mise-project/mise.toml"
            misePrefix=$(jq -er .shellCommandPrefix ${piSettings})
            (
              cd -P "$TMPDIR/mise-project"
              MISE_TRUSTED_CONFIG_PATHS="$PWD" bash -ec "$(printf '%s\n' "$misePrefix" \
                'test "$PI_MISE_TEST" = active && test "''${PATH%%:*}" = "$PWD/bin"')"
            )
            (
              cd "$TMPDIR/no-mise-project"
              bash -ec "$(printf '%s\n' "$misePrefix" 'test -z "''${PI_MISE_TEST+x}"')"
            )

            PI_OFFLINE=1 pi --help | grep -F -- '--codex-fast'
            PI_OFFLINE=1 pi --help | grep -F -- '--fff-mode'
            printf '%s\n' '{"type":"get_state"}' \
              | PI_OFFLINE=1 pi --mode rpc --no-session \
              | grep -F '"success":true'
            printf '%s\n' '{"type":"get_commands"}' \
              | PI_OFFLINE=1 pi --mode rpc --no-session \
              | jq -e 'select(.type == "response" and .command == "get_commands" and .success) | .data.commands | any(.name == "subagents-doctor") and any(.name == "review" and .source == "prompt") and any(.name == "skill:review" and .source == "skill")'

            touch "$out"
          ''
      );
    };
}
