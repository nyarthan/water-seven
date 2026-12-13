{ config, ... }:
{
  waterSeven.hosts.baratie = {
    platform = "darwin";
    system = "aarch64-darwin";
    deploymentReady = true;

    os = {
      # Only request MAS applications on a Mac with an App Store login.
      imports = [ config.modules.darwin.app-store ];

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
