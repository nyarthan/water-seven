{ config, inputs, ... }:
let
  inherit (config) modules;
in
{
  waterSeven.hosts.mini-merry = {
    platform = "nixos";
    system = "aarch64-linux";
    deploymentReady = true;

    os.imports = with modules.nixos; [
      account
      package-policy
      nix
      bootstrap
      bitwarden
      browser
      nixos
      ghostty-linux
      hyprland
      host-mini-merry
    ];

    home.imports = with modules.homeManager; [
      account
      bitwarden
      bash
      tmux
      ghostty
      neovim
      git
      workmux
      agents
      pi
      nixos
      ghostty-linux
      hyprland
      browser
    ];
  };

  modules.nixos.host-mini-merry = {
    imports = [ inputs.disko.nixosModules.disko ];

    networking.hostName = "mini-merry";
    system.stateVersion = "26.05";

    boot = {
      initrd.availableKernelModules = [
        "virtio_blk"
        "virtio_pci"
        "virtio_scsi"
        "virtio_gpu"
      ];
      kernelParams = [
        "console=tty0"
        "console=hvc0"
      ];
      loader = {
        efi.canTouchEfiVariables = true;
        systemd-boot.enable = true;
      };
    };

    disko.devices.disk.system = {
      type = "disk";
      device = "/dev/vda";
      content = {
        type = "gpt";
        partitions = {
          esp = {
            size = "1G";
            type = "EF00";
            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot";
              mountOptions = [ "umask=0077" ];
            };
          };

          encrypted = {
            size = "100%";
            content = {
              type = "luks";
              name = "crypted";
              passwordFile = "/tmp/water-seven-luks.key";
              settings.allowDiscards = true;
              content = {
                type = "filesystem";
                format = "ext4";
                mountpoint = "/";
              };
            };
          };
        };
      };
    };

    services.qemuGuest.enable = true;
  };

}
