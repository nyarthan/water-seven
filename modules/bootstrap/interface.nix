{
  config,
  lib,
  pkgs,
  ...
}:
let
  bootstrapFor =
    pkgs:
    import ../../packages/bootstrap.nix {
      inherit pkgs;
      inherit (config.waterSeven) hosts;
    };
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
