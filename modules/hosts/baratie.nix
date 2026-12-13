{ config, ... }:
let
  inherit (config) modules;
in
{
  waterSeven.hosts.baratie = {
    platform = "darwin";
    system = "aarch64-darwin";
    deploymentReady = true;

    os.imports = with modules.darwin; [
      account
      package-policy
      nix
      bootstrap
      bitwarden
      browser
      darwin
      ghostty-darwin
      chrome
      mos
      baratie-applications
      aerospace
      macos-defaults
      git
      mini-merry-vm
      host-baratie
    ];

    home.imports = with modules.homeManager; [
      account
      bitwarden
      bash
      tmux
      ghostty
      neovim
      git
      workmux
      agents
      pi
      pi-web
      darwin
      ghostty-darwin
      aerospace
      mos
      baratie-tools
      browser-launchers
      pi-portal
      pi-services
    ];
  };

  modules.darwin.host-baratie = {
    nix = {
      linux-builder.enable = true;
      settings.trusted-users = [ "jannis" ];
    };

    security.pam.services.sudo_local = {
      reattach = true;
      touchIdAuth = true;
    };

    networking = {
      computerName = "baratie";
      hostName = "baratie";
      localHostName = "baratie";
    };

    system.stateVersion = 6;
  };

}
