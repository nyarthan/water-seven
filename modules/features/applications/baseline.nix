{
  modules = {
    system = { pkgs, ... }: {
      environment.systemPackages = [
        pkgs.bitwarden-desktop
        pkgs.google-chrome
      ];
    };

    darwin = { pkgs, ... }: {
      fonts.packages = [ pkgs.iosevka ];
    };

    home = { pkgs, ... }: {
      home.packages = [ pkgs.bitwarden-cli ];
    };
  };
}
