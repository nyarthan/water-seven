{
  config,
  lib,
  pkgs,
  system,
  ...
}:
let
  inherit (config.waterSeven) hosts username;
  onSystem = lib.filterAttrs (_: host: host.system == system) hosts;

  forHosts =
    feature: check:
    lib.mapAttrs' (
      name: host:
      let
        configuration =
          if host.platform == "nixos" then
            config.configurations.nixosConfigurations.${name}
          else
            config.configurations.darwinConfigurations.${name};
        os = configuration.config;
      in
      lib.nameValuePair "${feature}-${name}" (check {
        inherit name host os;
        home = os.home-manager.users.${username};
        build = if host.platform == "nixos" then os.system.build.toplevel else configuration.system;
      })
    ) onSystem;
in
{
  _module.args.forHosts = forHosts;

  checks = forHosts "host" ({ build, ... }: build) // {
    fleet-schema =
      assert lib.assertMsg (
        lib.attrNames hosts == [
          "baratie"
          "mini-merry"
          "mini-sunny"
          "striker"
        ]
      ) "Water Seven's fleet must contain its four declared hosts";
      assert lib.assertMsg (
        lib.attrNames (lib.filterAttrs (_: host: host.deploymentReady) hosts) == [
          "baratie"
          "mini-merry"
          "mini-sunny"
          "striker"
        ]
      ) "Only reviewed hosts may be deployment-ready";
      pkgs.runCommand "water-seven-fleet-schema" { } "touch $out";
  };
}
