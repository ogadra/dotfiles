{ config, pkgs, ... }:

{
  # Bootloader
  boot.loader.systemd-boot.enable = true;
  # Number of generations kept as boot entries; 10 fits the 1GB ESP at roughly 60MB of kernel and initrd per generation
  boot.loader.systemd-boot.configurationLimit = 10;
  boot.loader.efi.canTouchEfiVariables = true;

  # Wireless support via wpa_supplicant
  # networking.wireless.enable = true;

  # Network proxy
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Networking
  networking.networkmanager.enable = true;
  networking.networkmanager.dns = "none";
  networking.nameservers = [
    "1.1.1.1"
    "1.0.0.1"
  ];

  # Time zone
  time.timeZone = "Asia/Tokyo";

  # Touchpad support, already on in most desktopManagers
  # services.xserver.libinput.enable = true;

  # User account; set a password with `passwd`
  users.users.ogadra = {
    isNormalUser = true;
    description = "ogadra";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
  };

  nixpkgs.config.allowUnfree = true;

  # Packages in the system profile; search with `nix search wget`
  environment.systemPackages = with pkgs; [
    net-tools
  ];

  # Programs needing SUID wrappers or a user session
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # OpenSSH daemon
  # services.openssh.enable = true;

  # Firewall ports, and the firewall itself
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # networking.firewall.enable = false;

  # Pins defaults for stateful data such as file locations and database versions, so leave it at the release this system was first installed from
  system.stateVersion = "25.11";

  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      # CI pushes every profile build here, so patched packages are fetched instead of built locally
      extra-substituters = [ "https://ogadra-dotfiles.cachix.org" ];
      extra-trusted-public-keys = [
        "ogadra-dotfiles.cachix.org-1:hgpwhjgHgG8SdvBvqUvkXf0nWeSanlmM6htTOX86x6U="
      ];
    };
  };

}
