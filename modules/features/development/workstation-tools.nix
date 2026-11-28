{ inputs, lib, ... }:
{
  modules = {
    darwin.striker-tools = {
      homebrew.brews = [ "mole" ];
    };

    homeManager = {
      striker-tools =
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
          home.packages =
            (with pkgs; [
              act
              awscli2
              cloudflared
              dust
              gh
              hyperfine
              k9s
              lazygit
              turbo
              uv
              unstable.bws
              unstable.claude-code
              unstable.opencode
              unstable.rtk
              unstable.worktrunk
            ])
            ++ lib.optionals pkgs.stdenv.isLinux [ pkgs.mole ];
        };

      baratie-tools =
        { pkgs, ... }:
        let
          unstable = import inputs.nixpkgs-unstable {
            inherit (pkgs.stdenv.hostPlatform) system;
          };
        in
        {
          home = {
            packages = [
              pkgs.dust
              pkgs.gh
              pkgs.k9s
              pkgs.lazygit
              pkgs.uv
              (pkgs.callPackage ../../../packages/linearis.nix { })
              unstable.opencode
            ];
            sessionPath = [ "$HOME/.local/share/uv/bin" ];
            sessionVariables = {
              DO_NOT_TRACK = "1";
              UV_TOOL_BIN_DIR = "$HOME/.local/share/uv/bin";
            };
          };
        };
    };
  };
}
