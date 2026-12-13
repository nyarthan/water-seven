{ config, pkgs, ... }:
let
  switchFor =
    pkgs:
    pkgs.writeShellApplication {
      name = "water-seven-switch";
      runtimeEnv = {
        WATER_SEVEN_ACCOUNT = config.waterSeven.username;
        WATER_SEVEN_PROJECTS = config.waterSeven.projectsDirectory;
      };
      runtimeInputs = [
        pkgs.coreutils
        pkgs.git
        pkgs.gnugrep
        pkgs.gnutar
        pkgs.nix
      ];
      text = builtins.readFile ../../scripts/switch.sh;
    };
in
{
  packages.switch = switchFor pkgs;
  modules.system = { pkgs, ... }: {
    environment.systemPackages = [ (switchFor pkgs) ];
  };
}
