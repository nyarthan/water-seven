{
  waterSeven.hosts.striker = {
    system = "x86_64-linux";
    deploymentReady = true;

    os =
      { config, lib, ... }:
      {
        system.stateVersion = "26.05";

        boot = {
          initrd.availableKernelModules = [
            "xhci_pci"
            "thunderbolt"
            "nvme"
            "uas"
            "sd_mod"
            "sdhci_pci"
          ];
          kernelModules = [ "kvm-intel" ];
        };

        disko.devices.disk.system.device = "/dev/nvme0n1";

        hardware = {
          bluetooth.enable = true;
          cpu.intel = {
            npu.enable = true;
            updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
          };
          enableRedistributableFirmware = true;
          nvidia = {
            modesetting.enable = true;
            open = true;
            powerManagement.enable = true;
            prime = {
              intelBusId = "PCI:0@0:2:0";
              nvidiaBusId = "PCI:2@0:0:0";
              offload = {
                enable = true;
                enableOffloadCmd = true;
              };
            };
          };
          tuxedo-drivers.enable = true;
        };

        services = {
          fstrim.enable = true;
          fwupd.enable = true;
          power-profiles-daemon.enable = true;
          thermald.enable = true;
          xserver.videoDrivers = [ "nvidia" ];
        };
      };
  };
}
