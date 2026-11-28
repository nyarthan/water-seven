{ lib, ... }:
let
  inherit (lib) mkOption types;
in
{
  options = {
    modules = mkOption {
      type = types.attrsOf (types.lazyAttrsOf types.deferredModule);
      default = { };
      description = "Reusable NixOS, Darwin, and Home Manager feature modules.";
    };
    configurations = mkOption {
      type = types.lazyAttrsOf (types.lazyAttrsOf types.raw);
      default = { };
      description = "Evaluated host configurations.";
    };
    perSystem = mkOption {
      type = types.deferredModule;
      default = { };
      description = "Packages, checks, and development tools for the requested system.";
    };
    systems = mkOption {
      type = types.listOf types.str;
      default = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];
    };
  };
}
