{ config, lib, ... }:
{
  perSystem = { pkgs, forHosts, ... }: {
    checks = forHosts "workmux" (
      {
        name,
        home,
        ...
      }:
      let
        workmuxConfig =
          pkgs.writeText "water-seven-workmux.yaml"
            home.xdg.configFile."workmux/config.yaml".text;
        workmuxPackage = lib.findFirst (package: lib.getName package == "workmux") null home.home.packages;
        piExtensions = home.home.file.".pi/agent/extensions".source;
        workmuxExtension = "${piExtensions}/workmux-status.ts";
      in
      assert lib.assertMsg (
        workmuxPackage != null
        && home.programs.bash.shellAliases.wm == "workmux"
        && lib.hasInfix "agent: pi" home.xdg.configFile."workmux/config.yaml".text
        && lib.hasInfix "mode: window" home.xdg.configFile."workmux/config.yaml".text
        && lib.hasInfix "setup_wizard: false" home.xdg.configFile."workmux/config.yaml".text
        &&
          lib.hasInfix "/${config.waterSeven.projectsDirectory}/worktrees/{project}"
            home.xdg.configFile."workmux/config.yaml".text
      ) "Workmux must retain its Pi workflow and project-specific worktree directory";
      pkgs.runCommand "water-seven-workmux-${name}"
        {
          nativeBuildInputs = [ workmuxPackage ];

        }
        ''
          grep -Fx 'agent: pi' ${workmuxConfig}
          grep -Fx 'mode: window' ${workmuxConfig}
          grep -Fx 'setup_wizard: false' ${workmuxConfig}
          grep -Fx 'worktree_dir: "${home.home.homeDirectory}/${config.waterSeven.projectsDirectory}/worktrees/{project}"' ${workmuxConfig}
          grep -F 'pi.exec("workmux", ["register-agent"])' ${workmuxExtension}
          grep -F 'pi.on("ui_prompt_start"' ${workmuxExtension}
          export HOME="$TMPDIR/home"
          export XDG_CONFIG_HOME="$HOME/.config"
          mkdir -p "$XDG_CONFIG_HOME/workmux"
          cp ${workmuxConfig} "$XDG_CONFIG_HOME/workmux/config.yaml"
          workmux --version
          workmux completions bash >/dev/null

          touch "$out"
        ''
    );
  };
}
