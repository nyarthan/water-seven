{
  system ? builtins.currentSystem,
  revision ? null,
}:
let
  inputs = import ./.tack;
  inherit (inputs.nixpkgs) lib;
  fleet =
    (lib.evalModules {
      specialArgs = {
        inherit inputs revision system;
        pkgs = import inputs.nixpkgs { inherit system; };
      };
      modules = [ (inputs.import-tree ./modules) ];
    }).config;
in
assert lib.assertMsg (builtins.elem system fleet.systems)
  "Unsupported Water Seven system: ${system}";
fleet.configurations
// {
  inherit (fleet)
    waterSeven
    systems
    checks
    packages
    devShell
    formatter
    ;
}
