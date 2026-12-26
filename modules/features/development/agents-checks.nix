{
  lib,
  pkgs,
  forHosts,
  ...
}:
{
  checks = forHosts "agents" (
    {
      name,
      home,
      ...
    }:
    let
      source = ../../../native/agents;
      agentSkills = home.home.file.".agents/skills".source;
      piAgentPolicy = home.home.file.".pi/agent/AGENTS.md".source;
      openCodeAgentPolicy = home.xdg.configFile."opencode/AGENTS.md".source;
    in
    assert lib.assertMsg (
      home.home.file ? ".pi/agent/AGENTS.md"
      && home.home.file ? ".agents/skills"
      && home.xdg.configFile ? "opencode/AGENTS.md"
    ) "Agent harnesses must share the policy and skills";
    pkgs.runCommand "water-seven-agents-${name}"
      {
        nativeBuildInputs = [
          pkgs.ruby
          pkgs.jq
        ];
        inherit source;
      }
      ''
        ruby "$source/scripts/check-skills.rb" ${agentSkills}
        grep -Fx 'disable-model-invocation: true' ${agentSkills}/update-pr/SKILL.md
        test ! -e ${agentSkills}/workmux
        test ! -e ${agentSkills}/worktree-orchestration
        grep -F 'rex __internal skill --feature-session-naming=false' ${agentSkills}/rex/SKILL.md
        cmp ${piAgentPolicy} ${openCodeAgentPolicy}
        grep -Fx '# Global agent policy' ${piAgentPolicy}
        grep -F 'When in doubt, ask for permission' ${piAgentPolicy}
        grep -F 'Never fabricate results' ${piAgentPolicy}
        ! grep -F 'RTK' ${piAgentPolicy}

        export HOME="$TMPDIR/home"
        mkdir -p "$HOME"
        settings="$HOME/.claude/settings.json"
        run() { "$@"; }
        activate() {
          ${home.home.activation.ensureClaudeRetention.data}
        }
        activate
        jq -e '. == {cleanupPeriodDays: 185}' "$settings"
        echo '{"cleanupPeriodDays": 10, "other": {"keep": true}}' > "$settings"
        activate
        jq -e '. == {cleanupPeriodDays: 185, other: {keep: true}}' "$settings"
        echo '{"cleanupPeriodDays":365}' > "$settings"
        activate
        grep -Fx '{"cleanupPeriodDays":365}' "$settings"
        echo '{"other":1}' > "$settings"
        activate
        jq -e '. == {cleanupPeriodDays: 185, other: 1}' "$settings"
        echo 'invalid' > "$settings"
        if activate 2>/dev/null; then exit 1; fi
        grep -Fx invalid "$settings"

        touch "$out"
      ''
  );
}
