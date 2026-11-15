{ inputs, lib, ... }:
{
  flake.modules = {
    darwin.role-work = {
      homebrew.brews = [ "mole" ];
    };

    homeManager = {
      role-work =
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

      role-personal =
        { pkgs, ... }:
        let
          unstable = import inputs.nixpkgs-unstable {
            inherit (pkgs.stdenv.hostPlatform) system;
          };
        in
        {
          home.packages = [
            pkgs.dust
            pkgs.gh
            pkgs.k9s
            pkgs.lazygit
            pkgs.uv
            (pkgs.callPackage ../../../packages/linearis.nix { })
            unstable.opencode
          ];

          home.sessionPath = [ "$HOME/.local/share/uv/bin" ];

          home.sessionVariables = {
            DO_NOT_TRACK = "1";
            UV_TOOL_BIN_DIR = "$HOME/.local/share/uv/bin";
          };
        };
    };
  };
}
