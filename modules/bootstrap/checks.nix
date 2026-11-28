{
  perSystem =
    {
      config,
      pkgs,
      ...
    }:
    let
      bootstrap = config.packages.bootstrap;
      source = pkgs.lib.fileset.toSource {
        root = ../..;
        fileset = pkgs.lib.fileset.unions [
          ../../install
          ../../scripts/bootstrap.sh
          ../../scripts/check.sh
          ./check.py
        ];
      };
      # Apple's SSH has Local Network permission; Nix's ad-hoc-signed SSH does not.
      sshRuntimeCheck =
        if pkgs.stdenv.isDarwin then
          "! grep -F '${pkgs.lib.getBin pkgs.openssh}/bin' '${bootstrap}/bin/bootstrap'"
        else
          "grep -F '${pkgs.lib.getBin pkgs.openssh}/bin' '${bootstrap}/bin/bootstrap'";
    in
    {
      checks.bootstrap-ssh-runtime = pkgs.runCommand "bootstrap-ssh-runtime" { } ''
        ${sshRuntimeCheck}
        touch "$out"
      '';
      checks.bootstrap =
        pkgs.runCommand "water-seven-bootstrap"
          {
            nativeBuildInputs = [
              pkgs.bash
              pkgs.python3
            ];
            inherit source;
          }
          ''
            bash -n "$source/install"
            bash -n "$source/scripts/bootstrap.sh"
            bash -n "$source/scripts/check.sh"
            grep -F 'COPYFILE_DISABLE=1 tar -C "$CHECKOUT_TRANSFER"' "$source/scripts/bootstrap.sh"
            python "$source/modules/bootstrap/check.py" "$source/scripts/bootstrap.sh"
            touch "$out"
          '';
    };
}
