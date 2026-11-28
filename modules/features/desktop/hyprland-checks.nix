{ lib, ... }:
{
  perSystem =
    {
      pkgs,
      forHosts,
      ...
    }:
    {
      checks = lib.optionalAttrs pkgs.stdenv.isLinux (
        forHosts "hyprland" (
          {
            name,
            home,
            ...
          }:
          let
            source = ../../../native/hypr;
            hyprlandPaths =
              pkgs.writeText "water-seven-hyprland-paths.lua"
                home.xdg.configFile."hypr/water_seven/paths.lua".text;
            hyprlandBindings =
              pkgs.writeText "water-seven-hyprland-bindings.lua"
                home.xdg.configFile."hypr/water_seven/bindings.lua".text;
          in

          pkgs.runCommand "water-seven-hyprland-${name}"
            {
              nativeBuildInputs = [ pkgs.hyprland ];
              inherit source;
            }
            ''
              export HOME="$TMPDIR/home"
              export XDG_CONFIG_HOME="$HOME/.config"
              export XDG_RUNTIME_DIR="$TMPDIR/runtime"
              mkdir -p "$XDG_RUNTIME_DIR"
              mkdir -p "$XDG_CONFIG_HOME/hypr/water_seven"
              cp "$source/hyprland.lua" "$XDG_CONFIG_HOME/hypr/hyprland.lua"
              cp "${hyprlandPaths}" "$XDG_CONFIG_HOME/hypr/water_seven/paths.lua"
              cp "${hyprlandBindings}" "$XDG_CONFIG_HOME/hypr/water_seven/bindings.lua"
              Hyprland --verify-config --config "$XDG_CONFIG_HOME/hypr/hyprland.lua"

              touch "$out"
            ''
        )
      );
    };
}
