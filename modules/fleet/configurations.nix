{
  config,
  inputs,
  revision,
  lib,
  ...
}:
let
  cfg = config.waterSeven;
  inherit (config) modules;

  nixosHosts = lib.filterAttrs (_: host: host.platform == "nixos") cfg.hosts;
  darwinHosts = lib.filterAttrs (_: host: host.platform == "darwin") cfg.hosts;

  platformMatchesSystem =
    host:
    if host.platform == "nixos" then
      lib.hasSuffix "-linux" host.system
    else
      lib.hasSuffix "-darwin" host.system;

  mkHost =
    name: host:
    let
      isLinux = host.platform == "nixos";
      build = if isLinux then inputs.nixpkgs.lib.nixosSystem else inputs.nix-darwin.lib.darwinSystem;
      homeManager =
        if isLinux then inputs.home-manager.nixosModules else inputs.home-manager.darwinModules;
      features = modules.${host.platform};
    in
    assert lib.assertMsg (platformMatchesSystem host)
      "Water Seven host ${name} has platform ${host.platform} but system ${host.system}";
    build {
      modules = [
        homeManager.home-manager
        features.platform
        features.user
        host.os
        {
          networking = {
            hostName = name;
          }
          // lib.optionalAttrs (!isLinux) {
            computerName = name;
            localHostName = name;
          };
          nixpkgs.hostPlatform = host.system;
          system.configurationRevision = revision;
          home-manager = {
            useGlobalPkgs = true;
            useUserPackages = true;
          };
        }
      ];
    };
in
{
  configurations = {
    nixosConfigurations = lib.mapAttrs mkHost nixosHosts;
    darwinConfigurations = lib.mapAttrs mkHost darwinHosts;
  };
}
