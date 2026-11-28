{
  system ? builtins.currentSystem,
  revision ? null,
}:
let
  inputs = import ./.tack;
  inherit (inputs.nixpkgs) lib;
  fleet =
    (lib.evalModules {
      specialArgs = { inherit inputs revision; };
      modules = [ (inputs.import-tree ./modules) ];
    }).config;

  pkgs = import inputs.nixpkgs { inherit system; };
  hosts = lib.mapAttrs (
    name: host:
    let
      os =
        if host.platform == "nixos" then
          fleet.configurations.nixosConfigurations.${name}.config
        else
          fleet.configurations.darwinConfigurations.${name}.config;
    in
    {
      inherit name host os;
      home = os.home-manager.users.${fleet.waterSeven.username};
    }
  ) (lib.filterAttrs (_: host: host.system == system) fleet.waterSeven.hosts);
  source = lib.cleanSourceWith {
    src = ./.;
    filter = path: type: lib.cleanSourceFilter path type && baseNameOf path != "node_modules";
  };
  perSystem =
    (lib.evalModules {
      specialArgs = {
        inherit
          pkgs
          system
          inputs
          source
          ;
        # Feature checks receive every host on this system, never a representative.
        forHosts =
          feature: check:
          lib.mapAttrs' (name: host: lib.nameValuePair "${feature}-${name}" (check host)) hosts;
      };
      modules = [
        ({ lib, ... }: {
          options = {
            checks = lib.mkOption {
              type = lib.types.attrsOf lib.types.package;
              default = { };
            };
            packages = lib.mkOption {
              type = lib.types.attrsOf lib.types.package;
              default = { };
            };
            devShell = lib.mkOption { type = lib.types.package; };
            formatter = lib.mkOption { type = lib.types.package; };
          };
        })
        fleet.perSystem
      ];
    }).config;
in
assert lib.assertMsg (builtins.elem system fleet.systems)
  "Unsupported Water Seven system: ${system}";
fleet.configurations
// {
  inherit (fleet) waterSeven systems;
  inherit (perSystem)
    checks
    packages
    devShell
    formatter
    ;
}
