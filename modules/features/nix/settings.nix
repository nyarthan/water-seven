{ inputs, ... }:
{
  modules.system = { pkgs, ... }: {
    environment.systemPackages = [
      (import inputs.nixpkgs-unstable { inherit (pkgs.stdenv.hostPlatform) system; }).tack
    ];
    nix.settings = {
      # Tack 1.0.1 uses flakes-enabled fetchTree for GitHub pins; other
      # projects and upstream tools may also use flakes.
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      warn-dirty = true;
    };
  };
}
