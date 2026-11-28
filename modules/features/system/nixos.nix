{ config, ... }:
let
  username = config.waterSeven.username;
in
{
  modules.nixos.nixos = {
    networking = {
      firewall.enable = true;
      networkmanager.enable = true;
    };

    services = {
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
  };

  modules.homeManager.nixos = {
    home.homeDirectory = "/home/${username}";
    xdg.enable = true;
  };
}
