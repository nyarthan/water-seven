{ lib, ... }:
let
  inherit (lib) mkOption types;
  target = mkOption { type = types.deferredModule; };
  packages = mkOption { type = types.attrsOf types.package; };
in
{
  options = {
    # Each feature contributes directly to the targets it affects.
    modules = {
      system = target;
      nixos = target;
      darwin = target;
      home = target;
      nixosHome = target;
      darwinHome = target;
    };

    configurations = mkOption {
      type = types.lazyAttrsOf (types.lazyAttrsOf types.raw);
      description = "Evaluated host configurations.";
    };
    systems = mkOption {
      type = types.listOf types.str;
      default = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];
    };

    checks = packages;
    inherit packages;
    devShell = mkOption { type = types.package; };
    formatter = mkOption { type = types.package; };
  };
}
