{ config, lib, ... }:
let
  deploymentReadyHosts = lib.attrNames (
    lib.filterAttrs (_: host: host.deploymentReady) config.waterSeven.hosts
  );
  bootstrapFor = pkgs: import ../../packages/bootstrap.nix { inherit pkgs deploymentReadyHosts; };
in
{
  perSystem = { pkgs, ... }: {
    packages.bootstrap = bootstrapFor pkgs;
  };

  modules.nixos.bootstrap = { pkgs, ... }: {
    environment.systemPackages = [ (bootstrapFor pkgs) ];
  };

  modules.darwin.bootstrap = { pkgs, ... }: {
    options.waterSeven.bootstrap.followUpSteps = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Interactive macOS follow-up steps reported after bootstrap.";
    };
    config.environment.systemPackages = [ (bootstrapFor pkgs) ];
  };
}
