{ config, ... }:
let
  inherit (config) modules;
  username = "jannis";

  userFeatures =
    features: with features; [
      account
      bitwarden
      browser
      chrome
      applications
    ];

  home = with modules.homeManager; [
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
    pi-portal
    pi-services
    workstation-tools
    media
  ];
in
{
  waterSeven.username = username;

  modules.nixos.user = {
    imports = userFeatures modules.nixos;
    home-manager.users.${username}.imports = home ++ [ modules.homeManager.browser ];
  };

  modules.darwin.user = {
    imports =
      userFeatures modules.darwin
      ++ (with modules.darwin; [
        git
        mos
        utm
      ]);
    home-manager.users.${username}.imports =
      home
      ++ (with modules.homeManager; [
        mos
        browser-launchers
      ]);
  };
}
