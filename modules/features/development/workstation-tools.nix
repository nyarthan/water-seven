{ inputs, lib, ... }:
{
  modules.homeManager.workstation-tools =
    { pkgs, ... }:
    let
      unstable = import inputs.nixpkgs-unstable {
        inherit (pkgs.stdenv.hostPlatform) system;
        config.allowUnfreePredicate =
          package:
          builtins.elem (lib.getName package) [
            "bws"
            "claude-code"
          ];
      };
    in
    {
      home = {
        packages = with pkgs; [
          act
          awscli2
          cloudflared
          dust
          gh
          hyperfine
          k9s
          lazygit
          (callPackage ../../../packages/linearis.nix { })
          # Stable Mole is marked broken on Darwin.
          (if stdenv.isDarwin then unstable.mole else mole)
          turbo
          uv
          unstable.bws
          unstable.claude-code
          unstable.opencode
          unstable.rtk
          unstable.worktrunk
        ];
        sessionPath = [ "$HOME/.local/share/uv/bin" ];
        sessionVariables = {
          DO_NOT_TRACK = "1";
          UV_TOOL_BIN_DIR = "$HOME/.local/share/uv/bin";
        };
      };
    };
}
