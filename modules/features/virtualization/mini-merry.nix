{
  modules.darwin.mini-merry-vm = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.utm ];
  };
}
