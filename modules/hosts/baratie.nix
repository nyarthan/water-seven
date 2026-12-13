{ config, ... }:
{
  waterSeven.hosts.baratie = {
    system = "aarch64-darwin";
    deploymentReady = true;

    os = {
      # Only request MAS applications on a Mac with an App Store login.
      homebrew.masApps."P-touch Editor" = 1453365242;

      nix = {
        linux-builder.enable = true;
        settings.trusted-users = [ config.waterSeven.username ];
      };

      security.pam.services.sudo_local = {
        reattach = true;
        touchIdAuth = true;
      };
    };
  };
}
