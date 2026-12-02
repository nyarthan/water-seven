{ lib, ... }:
{
  perSystem =
    {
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
            nativeBuildInputs = [ pkgs.ruby ];
            inherit source;
          }
          ''
            ruby "$source/scripts/check-skills.rb" ${agentSkills}
            test ! -e ${agentSkills}/workmux
            test ! -e ${agentSkills}/worktree-orchestration
            grep -F 'rex __internal skill --feature-session-naming=false' ${agentSkills}/rex/SKILL.md
            cmp ${piAgentPolicy} ${openCodeAgentPolicy}
            grep -Fx '# Global agent policy' ${piAgentPolicy}
            grep -F 'When in doubt, ask for permission' ${piAgentPolicy}
            grep -F 'Never fabricate results' ${piAgentPolicy}
            ! grep -F 'RTK' ${piAgentPolicy}

            touch "$out"
          ''
      );
    };
}
