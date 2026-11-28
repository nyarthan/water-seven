{ config, ... }:
let
  inherit (config) modules;
in
{
  waterSeven.hosts.mini-sunny = {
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
      aerospace
      macos-defaults
      git
      host-mini-sunny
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
      darwin
      ghostty-darwin
      aerospace
    ];
  };

  modules.darwin.host-mini-sunny = {
    networking = {
      computerName = "mini-sunny";
      hostName = "mini-sunny";
      localHostName = "mini-sunny";
    };

    system.stateVersion = 6;
  };

}
