{ pkgs, deploymentReadyHosts }:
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
  text = ''
    WATER_SEVEN_DEPLOYMENT_READY_HOSTS=${pkgs.lib.escapeShellArg (pkgs.lib.concatStringsSep " " deploymentReadyHosts)}
    ${builtins.readFile ../scripts/bootstrap.sh}
  '';
}
