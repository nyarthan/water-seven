{
  config,
  lib,
  pkgs,
  ...
}:
let
  deploymentReadyHosts = lib.attrNames (
    lib.filterAttrs (_: host: host.deploymentReady) config.waterSeven.hosts
  );
  bootstrapFor = pkgs: import ../../packages/bootstrap.nix { inherit pkgs deploymentReadyHosts; };
in
{
  packages.bootstrap = bootstrapFor pkgs;

  modules.system = { pkgs, ... }: {
    environment.systemPackages = [ (bootstrapFor pkgs) ];
  };

  modules.darwin = {
    options.waterSeven.bootstrap.followUpSteps = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Interactive macOS follow-up steps reported after bootstrap.";
    };
  };
}
