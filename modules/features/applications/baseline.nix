{
  modules = {
    nixos.bitwarden = { pkgs, ... }: {
      environment.systemPackages = [ pkgs.bitwarden-desktop ];
    };

    darwin.bitwarden = { pkgs, ... }: {
      fonts.packages = [ pkgs.iosevka ];
      environment.systemPackages = [ pkgs.bitwarden-desktop ];
    };

    homeManager.bitwarden = { pkgs, ... }: {
      home.packages = [ pkgs.bitwarden-cli ];
    };

    nixos.chrome = { pkgs, ... }: {
      environment.systemPackages = [ pkgs.google-chrome ];
    };

    darwin.chrome = { pkgs, ... }: {
      environment.systemPackages = [ pkgs.google-chrome ];
    };
  };
}
