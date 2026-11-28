{ lib, ... }:
{
  perSystem =
    {
      pkgs,
      forHosts,
      ...
    }:
    {
      checks = forHosts "bash" (
        {
          name,
          home,
          ...
        }:
        let
          source = ../../../native/bash;
          devenvPackage = lib.findFirst (package: lib.getName package == "devenv") null home.home.packages;
          devenvConfig = home.xdg.configFile."devenv/config.yaml".source;
          miseConfig = home.xdg.configFile."mise/config.toml".source;
        in
        assert lib.assertMsg home.programs.atuin.settings.enter_accept
          "Atuin must retain enter_accept behavior during migration";
        assert lib.assertMsg (lib.versionAtLeast home.programs.mise.package.version "2026.7.0")
          "Mise must satisfy the minimum required version";
        assert lib.assertMsg (
          devenvPackage != null
          && lib.versionAtLeast devenvPackage.version "2.4.0"
          && lib.hasInfix "viewport: top" home.xdg.configFile."devenv/config.yaml".text
        ) "Shared workstations must provide devenv 2.4 or newer with a top-aligned TUI";

        pkgs.runCommand "water-seven-bash-${name}"
          {
            nativeBuildInputs = [
              pkgs.bash
              devenvPackage
            ];
            inherit source;
          }
          ''
            bash -n "$source/bashrc"
            grep -F 'eval "$(devenv hook bash)"' "$source/bashrc"
            devenv hook bash >/dev/null
            devenv --user-config ${devenvConfig} user-config validate
            grep -Fx '[tools]' ${miseConfig}
            ! grep -F '=' ${miseConfig}

            touch "$out"
          ''
      );
    };
}
