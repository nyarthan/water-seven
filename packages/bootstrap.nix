{ pkgs, hosts }:
let
  inherit (pkgs) lib;
  ready = lib.filterAttrs (_: host: host.deploymentReady) hosts;
  platforms = lib.mapAttrsToList (name: host: "${host.platform}:${name}") hosts;
in
pkgs.writeShellApplication {
  name = "bootstrap";
  runtimeInputs = [
    pkgs.coreutils
    pkgs.git
    pkgs.gnugrep
    pkgs.nix
    pkgs.nixos-anywhere
  ]
  ++ pkgs.lib.optionals pkgs.stdenv.isLinux [
    pkgs.openssh
    pkgs.util-linux
  ];
  runtimeEnv = {
    WATER_SEVEN_HOSTS = lib.concatStringsSep " " platforms;
    WATER_SEVEN_DEPLOYMENT_READY_HOSTS = lib.concatStringsSep " " (lib.attrNames ready);
  };
  text = builtins.readFile ../scripts/bootstrap.sh;
}
