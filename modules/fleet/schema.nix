{ config, lib, ... }:
let
  inherit (lib) mkOption types;
  inherit (config) systems;
in
{
  options.waterSeven = {
    username = mkOption {
      type = types.strMatching "[a-z_][a-z0-9_-]*";
      readOnly = true;
      description = "The Unix account managed across Water Seven workstations.";
    };

    projectsDirectory = mkOption {
      type = types.str;
      default = "Projects";
      readOnly = true;
      description = "The project directory below the managed user's home.";
    };

    hosts = mkOption {
      default = { };
      description = "The finite set of hosts managed by Water Seven.";
      type = types.lazyAttrsOf (
        types.submodule (
          { name, config, ... }: {
            options = {
              name = mkOption {
                type = types.str;
                default = name;
                readOnly = true;
              };

              system = mkOption { type = types.enum systems; };
              platform = mkOption {
                type = types.enum [
                  "nixos"
                  "darwin"
                ];
                readOnly = true;
                default = if lib.hasSuffix "-darwin" config.system then "darwin" else "nixos";
              };

              deploymentReady = mkOption {
                type = types.bool;
                description = "Whether guided bootstrap may activate or install this host.";
              };

              os = mkOption {
                type = types.deferredModule;
                default = { };
                description = "Machine-specific NixOS or nix-darwin settings.";
              };
            };
          }
        )
      );
    };
  };
}
