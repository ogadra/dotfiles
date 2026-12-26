# OS disk labeled at install; other disks keep UUIDs
{
  config,
  lib,
  pkgs,
  modulesPath,
  ...
}:

{
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  boot.initrd.availableKernelModules = [
    "nvme"
    "ahci"
    "xhci_pci"
    "usbhid"
    "usb_storage"
    "sd_mod"
  ];
  boot.initrd.kernelModules = [ ];
  boot.kernelModules = [ "kvm-intel" ];
  boot.extraModulePackages = [ ];

  fileSystems."/" = {
    device = "/dev/disk/by-label/nixos";
    fsType = "ext4";
  };

  # 0077 is the generate-config default
  fileSystems."/boot" = {
    device = "/dev/disk/by-label/BOOT";
    fsType = "vfat";
    options = [
      "fmask=0077"
      "dmask=0077"
    ];
  };

  fileSystems."/mnt/hdd1-nas-hdd" = {
    device = "/dev/disk/by-uuid/821fe3a3-33c3-4c59-a3ec-8810907a7c49";
    fsType = "ext4";
  };

  fileSystems."/mnt/ssd1-old-ubuntu" = {
    device = "/dev/disk/by-uuid/8b67bfc1-d41a-4591-99dc-e30ca14bceac";
    fsType = "ext4";
  };

  fileSystems."/mnt/ssd2-pop-os" = {
    device = "/dev/disk/by-uuid/cded7e3a-3728-4b42-bf80-1e9a7563743d";
    fsType = "ext4";
  };

  fileSystems."/mnt/hdd2-backup-hdd" = {
    device = "/dev/disk/by-uuid/622388db-7b54-413b-ba98-04359fd595ad";
    fsType = "ext4";
  };

  swapDevices = [
    {
      device = "/swapfile";
      # MiB
      size = 8192;
    }
  ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
}
