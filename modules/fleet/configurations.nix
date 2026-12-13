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

  mkHost =
    name: host:
    let
      isLinux = host.platform == "nixos";
      build = if isLinux then inputs.nixpkgs.lib.nixosSystem else inputs.nix-darwin.lib.darwinSystem;
      homeManager =
        if isLinux then inputs.home-manager.nixosModules else inputs.home-manager.darwinModules;
    in
    build {
      modules = [
        homeManager.home-manager
        modules.system
        modules.${host.platform}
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
            users.${cfg.username}.imports = [
              modules.home
              (if isLinux then modules.nixosHome else modules.darwinHome)
            ];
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
