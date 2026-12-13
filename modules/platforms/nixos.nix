{ config, ... }:
let
  username = config.waterSeven.username;
in
{
  modules.nixos.platform = {
    imports = with config.modules.nixos; [
      package-policy
      nix
      bootstrap
      ghostty-linux
      hyprland
    ];

    networking = {
      firewall.enable = true;
      networkmanager.enable = true;
    };

    services = {
      # Provide Secret Service for application-owned runtime credentials.
      gnome.gnome-keyring.enable = true;
      logind.settings.Login = {
        HandleLidSwitch = "suspend";
        HandleLidSwitchDocked = "ignore";
        HandleLidSwitchExternalPower = "suspend";
      };
      openssh.enable = false;
    };

    users = {
      # Passwords are independent bootstrap secrets and are set outside the
      # public configuration; declarative account identity remains authoritative.
      mutableUsers = true;
      users = {
        root.hashedPassword = "!";
        ${username}.extraGroups = [ "networkmanager" ];
      };
    };

    security.sudo.wheelNeedsPassword = true;

    home-manager.users.${username} = {
      imports = with config.modules.homeManager; [
        ghostty-linux
        hyprland
      ];
      home.homeDirectory = "/home/${username}";
      xdg.enable = true;
    };
  };
}
