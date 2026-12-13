{ lib, ... }:
{
  perSystem = { pkgs, forHosts, ... }: {
    checks = forHosts "workstation-tools" (
      { name, home, ... }:
      let
        installed = map (package: package.pname or (lib.getName package)) home.home.packages;
      in
      assert lib.assertMsg (lib.all (tool: builtins.elem tool installed) [
        "act"
        "awscli2"
        "bws"
        "claude-code"
        "cloudflared"
        "du-dust"
        "gh"
        "hyperfine"
        "k9s"
        "lazygit"
        "linearis"
        "mole"
        "opencode"
        "rtk"
        "turbo"
        "uv"
        "worktrunk"
      ]) "${name} must provide the shared development tools";
      assert lib.assertMsg (
        home.home.sessionVariables.UV_TOOL_BIN_DIR == "$HOME/.local/share/uv/bin"
        && builtins.elem "$HOME/.local/share/uv/bin" home.home.sessionPath
        && home.home.sessionVariables.DO_NOT_TRACK == "1"
      ) "${name} must expose uv-installed tools on PATH and disable tracking";
      pkgs.runCommand "water-seven-workstation-tools-${name}" { } "touch $out"
    );
  };
}
