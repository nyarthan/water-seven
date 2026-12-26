_: {
  modules.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      home.file = {
        ".agents/skills" = {
          source = ../../../native/agents/skills;
          force = true;
        };
        ".pi/agent/AGENTS.md" = {
          source = ../../../native/agents/AGENTS.md;
          force = true;
        };
      };

      xdg.configFile."opencode/AGENTS.md" = {
        source = ../../../native/agents/AGENTS.md;
        force = true;
      };

      home.activation = {
        # Merge at activation: the rest of Claude's settings are private, mutable user state.
        ensureClaudeRetention = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          run ${pkgs.python3}/bin/python3 ${./claude-retention.py}
        '';

        removeLegacySkillInstallerState = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          rm -f ${lib.escapeShellArg "${config.home.homeDirectory}/.agents/.skill-lock.json"}
        '';
      };
    };
}
