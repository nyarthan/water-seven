{
  waterSeven.hosts.mini-merry = {
    system = "aarch64-linux";
    deploymentReady = true;

    os = {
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
      };

      disko.devices.disk.system.device = "/dev/vda";

      services.qemuGuest.enable = true;
    };
  };
}
