{ lib, ... }:
{
  perSystem = { pkgs, forHosts, ... }: {
    checks = forHosts "baseline-applications" (
      {
        name,
        os,
        home,
        ...
      }:
      let
        names = map (package: package.pname or (lib.getName package));
        systemPackages = names os.environment.systemPackages;
        homePackages = names home.home.packages;
        hasAll = installed: lib.all (package: builtins.elem package installed);
      in
      assert lib.assertMsg (
        hasAll homePackages [
          "bitwarden-cli"
          "obsidian"
          "qbittorrent"
          (if pkgs.stdenv.isDarwin then pkgs.vlc-bin.pname else "vlc")
        ]
        && hasAll systemPackages [
          "bitwarden-desktop"
          "google-chrome"
        ]
      ) "Every workstation needs Bitwarden, Chrome and the shared media tools";
      assert lib.assertMsg (
        !pkgs.stdenv.isLinux
        || (
          hasAll systemPackages [
            "ausweisapp"
            "blender"
            "libreoffice"
            "proton-vpn"
            "tableplus"
            "yubioath-flutter"
          ]
          && (builtins.elem "slack" systemPackages == pkgs.stdenv.hostPlatform.isx86_64)
          && os.programs.steam.enable == pkgs.stdenv.hostPlatform.isx86_64
        )
      ) "NixOS must provide the shared applications where the architecture supports them";
      pkgs.runCommand "water-seven-baseline-applications-${name}" { } "touch $out"
    );
  };
}
