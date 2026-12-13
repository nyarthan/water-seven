{ config, pkgs, ... }:
let
  # The fixture has both platforms' entry points, none of which may be run.
  fixture = pkgs.runCommand "water-seven-switch-fixture" { } ''
    mkdir -p "$out/sw/bin" "$out/bin"
    touch "$out/nixos-version"
    for entry in activate sw/bin/darwin-rebuild bin/switch-to-configuration; do
      printf '#!%s\nexit 99\n' '${pkgs.runtimeShell}' > "$out/$entry"
      chmod +x "$out/$entry"
    done
  '';
in
{
  checks.switch =
    pkgs.runCommand "water-seven-switch-checks"
      {
        nativeBuildInputs = [
          pkgs.bash
          pkgs.coreutils
          pkgs.git
          pkgs.gnugrep
          pkgs.gnutar
          pkgs.python3
        ];
      }
      ''
        ${config.packages.switch}/bin/water-seven-switch --help
        python ${./check.py} ${../../scripts/switch.sh} ${fixture}
        touch "$out"
      '';
}
