{ config, lib, ... }:
{
  perSystem = { pkgs, forHosts, ... }: {
    checks =
      forHosts "host" (
        { name, host, ... }:
        if host.platform == "nixos" then
          config.configurations.nixosConfigurations.${name}.config.system.build.toplevel
        else
          config.configurations.darwinConfigurations.${name}.system
      )
      // {
        fleet-schema =
          assert lib.assertMsg (
            lib.attrNames config.waterSeven.hosts == [
              "baratie"
              "mini-merry"
              "mini-sunny"
              "striker"
            ]
          ) "Water Seven's fleet must contain its four declared hosts";
          assert lib.assertMsg (
            lib.attrNames (lib.filterAttrs (_: host: host.deploymentReady) config.waterSeven.hosts) == [
              "baratie"
              "mini-merry"
              "mini-sunny"
              "striker"
            ]
          ) "Only reviewed hosts may be deployment-ready";
          pkgs.runCommand "water-seven-fleet-schema" { } "touch $out";
      };
  };
}
