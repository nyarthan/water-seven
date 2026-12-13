{
  modules.home = { pkgs, ... }: {
    home.packages = with pkgs; [
      obsidian
      qbittorrent
      (if stdenv.isDarwin then vlc-bin else vlc)
    ];
  };
}
