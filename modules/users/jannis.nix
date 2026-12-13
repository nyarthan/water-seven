{ config, lib, ... }:
let
  username = "jannis";
in
{
  waterSeven.username = username;

  modules = {
    system = { pkgs, ... }: {
      users.users.${username}.shell = pkgs.bashInteractive;
      programs.bash.enable = true;
      environment.shells = [ pkgs.bashInteractive ];
    };

    nixos.users.users.${username} = {
      isNormalUser = true;
      uid = 1000;
      description = "Jannis";
      extraGroups = [ "wheel" ];
    };

    darwin = {
      users.users.${username}.home = "/Users/${username}";

      # Setup Assistant owns the administrator account, so it must not be in
      # nix-darwin's knownUsers. Enforce only the declared login shell.
      system.activationScripts.postActivation.text = lib.mkAfter ''
        /usr/bin/dscl . -create /Users/${username} UserShell /run/current-system/sw/bin/bash
      '';
    };

    home = {
      home = {
        inherit username;
        stateVersion = "26.05";
        sessionVariables.XDG_PROJECTS_DIR = "$HOME/${config.waterSeven.projectsDirectory}";
      };
      programs.home-manager.enable = true;
    };
  };
}
