{ config, lib, ... }:
{
  perSystem = { pkgs, forHosts, ... }: {
    checks = lib.optionalAttrs pkgs.stdenv.isLinux (
      forHosts "ghostty" (
        { name, home, ... }:
        let
          source = ../../../native/ghostty;
          checkout = "${home.home.homeDirectory}/${config.waterSeven.projectsDirectory}/water-seven";
          ghosttyFacts = pkgs.writeText "water-seven-ghostty.conf" (
            lib.replaceStrings [ "${checkout}/native/ghostty" ] [ "${source}" ]
              home.xdg.configFile."water-seven/generated/ghostty.conf".text
          );
        in
        pkgs.runCommand "water-seven-ghostty-${name}"
          {
            nativeBuildInputs = [ pkgs.ghostty ];
            inherit source;
          }
          ''
            export HOME="$TMPDIR/home"
            export XDG_CONFIG_HOME="$HOME/.config"
            mkdir -p "$XDG_CONFIG_HOME/ghostty" "$XDG_CONFIG_HOME/water-seven/generated"
            cp "$source/config" "$XDG_CONFIG_HOME/ghostty/config"
            cp "${ghosttyFacts}" "$XDG_CONFIG_HOME/water-seven/generated/ghostty.conf"
            ghostty +validate-config --config-file="$XDG_CONFIG_HOME/ghostty/config"
            touch "$out"
          ''
      )
    );
  };
}
