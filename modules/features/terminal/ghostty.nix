{ config, lib, ... }:
let
  projectsDirectory = config.waterSeven.projectsDirectory;

  tmuxCommandBindings = lib.concatStringsSep "\n" (
    [
      "keybind = cmd+h=esc:h"
      "keybind = cmd+j=esc:j"
      "keybind = cmd+k=esc:k"
      "keybind = cmd+l=esc:l"
    ]
    ++ map (number: "keybind = cmd+${toString number}=esc:${toString number}") (lib.range 1 9)
  );
in
{
  modules = {
    nixos.ghostty-linux = { pkgs, ... }: {
      environment.systemPackages = [ pkgs.ghostty ];
    };

    # The pinned nixpkgs Ghostty package does not support Darwin. Suppress
    # quarantine only for this declaratively trusted fallback, never globally.
    darwin.ghostty-darwin = {
      homebrew.casks = [
        {
          name = "ghostty";
          args.no_quarantine = true;
        }
      ];
    };

    homeManager = {
      ghostty =
        { config, ... }:
        let
          checkout = "${config.home.homeDirectory}/${projectsDirectory}/water-seven";
        in
        {
          xdg.configFile."ghostty/config".source =
            config.lib.file.mkOutOfStoreSymlink "${checkout}/native/ghostty/config";
        };

      ghostty-linux =
        { config, ... }:
        let
          checkout = "${config.home.homeDirectory}/${projectsDirectory}/water-seven";
        in
        {
          xdg.configFile."water-seven/generated/ghostty.conf".text = ''
            # Generated Linux fragment. Do not edit.
            config-file = ${checkout}/native/ghostty/linux.conf
            keybind = ctrl+shift+t=unbind
            keybind = ctrl+shift+e=unbind
            keybind = ctrl+shift+o=unbind
          '';
        };

      ghostty-darwin =
        { config, ... }:
        let
          checkout = "${config.home.homeDirectory}/${projectsDirectory}/water-seven";
        in
        {
          xdg.configFile."water-seven/generated/ghostty.conf".text = ''
            # Generated macOS fragment and terminal-layer translation. Do not edit.
            config-file = ${checkout}/native/ghostty/darwin.conf
            keybind = cmd+t=unbind
            keybind = cmd+d=unbind
            keybind = cmd+shift+d=unbind
            ${tmuxCommandBindings}
          '';
        };
    };
  };

  perSystem = { pkgs, forHosts, ... }: {
    checks = lib.optionalAttrs pkgs.stdenv.isDarwin (
      forHosts "ghostty" (
        { name, os, ... }:
        let
          casks = os.homebrew.casks;
        in
        assert lib.assertMsg (
          lib.all (cask: !(cask.args.no_quarantine or false) || cask.name == "ghostty") casks
          && lib.any (cask: cask.name == "ghostty" && (cask.args.no_quarantine or false)) casks
        ) "Only the trusted Ghostty fallback may bypass quarantine";
        pkgs.runCommand "water-seven-ghostty-${name}" { } "touch $out"
      )
    );
  };
}
