{
  lib,
  pkgs,
  forHosts,
  ...
}:
{
  checks = forHosts "workstation-tools" (
    { name, home, ... }:
    let
      # Check the user-facing commands, including aliases and packages whose
      # executable name differs from the package name.
      commands = {
        act = [ "act" ];
        awscli2 = [ "aws" ];
        bws = [ "bws" ];
        claude-code = [ "claude" ];
        cloudflared = [ "cloudflared" ];
        du-dust = [ "dust" ];
        gh = [ "gh" ];
        hyperfine = [ "hyperfine" ];
        k9s = [ "k9s" ];
        lazygit = [ "lazygit" ];
        linearis = [
          "linear"
          "linearis"
        ];
        mole = [ "mole" ];
        opencode = [ "opencode" ];
        rtk = [ "rtk" ];
        turbo = [ "turbo" ];
        uv = [
          "uv"
          "uvx"
        ];
        worktrunk = [ "wt" ];
      };
      installed = map (package: package.pname or (lib.getName package)) home.home.packages;
      missing = lib.subtractLists installed (lib.attrNames commands);
    in
    assert lib.assertMsg (
      missing == [ ]
    ) "${name} is missing development tools: ${lib.concatStringsSep ", " missing}";
    assert lib.assertMsg (
      home.home.sessionVariables.UV_TOOL_BIN_DIR == "$HOME/.local/share/uv/bin"
      && builtins.elem "$HOME/.local/share/uv/bin" home.home.sessionPath
      && home.home.sessionVariables.DO_NOT_TRACK == "1"
    ) "${name} must expose uv-installed tools on PATH and disable tracking";
    pkgs.runCommand "water-seven-workstation-tools-${name}" { } ''
      for command in ${lib.escapeShellArgs (lib.flatten (lib.attrValues commands))}; do
        if ! test -x "${home.home.path}/bin/$command"; then
          echo "Missing executable in ${name}'s Home Manager profile: $command" >&2
          exit 1
        fi
      done
      touch "$out"
    ''
  );
}
