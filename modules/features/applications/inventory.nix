{ inputs, lib, ... }:
{
  # Package-only applications live here. Integrations such as Helium and
  # Slack own their installation alongside their policies.
  modules = {
    system = { pkgs, ... }: {
      environment.systemPackages = with pkgs; [
        bitwarden-desktop
        google-chrome
        proton-vpn
      ];
    };

    home = { pkgs, ... }: {
      home.packages = with pkgs; [
        bitwarden-cli
        rbw
        pinentry-curses # rbw-agent prompts through pinentry.
        obsidian
        qbittorrent
        (if stdenv.isDarwin then vlc-bin else vlc)
      ];
    };

    darwinHome = { pkgs, ... }: {
      home.packages = [ pkgs.mos ];
    };

    nixos = { pkgs, ... }: {
      environment.systemPackages = with pkgs; [
        ausweisapp
        blender
        libreoffice
        tableplus
        yubioath-flutter
      ];

      # The Steam client needs x86 and 32-bit graphics support.
      programs.steam.enable = pkgs.stdenv.hostPlatform.isx86_64;
    };

    darwin =
      { pkgs, ... }:
      let
        unstable = import inputs.nixpkgs-unstable {
          inherit (pkgs.stdenv.hostPlatform) system;
          config.allowUnfreePredicate = package: lib.getName package == "whatsapp-for-mac";
        };
      in
      {
        environment.systemPackages = with pkgs; [
          orbstack
          utm
          unstable.whatsapp-for-mac
        ];

        homebrew.casks = [
          "affinity"
          "ausweisapp"
          "blender"
          "chatgpt"
          "libreoffice"
          "microsoft-teams"
          "steam"
          "tableplus"
          "yubico-authenticator"
        ];

        waterSeven.bootstrap.followUpSteps = [
          "Mos: open it, enable smooth scrolling and launch at login, then approve Accessibility access in System Settings > Privacy & Security > Accessibility when prompted."
          "When migrating an existing Mac, retain vendor-managed Logi Tune, Microsoft AutoUpdate, ScanSnap Home, and YubiKey Manager. Preserve device state and Steam data; see docs/migrations/baratie-app-migration.md."
          "ProtonVPN: if using ProtonVPN, review and approve its Network Extension when macOS requests consent."
        ];
      };
  };
}
