{ pkgs, ... }:
{
  # X11 windowing system; can go once the Wayland session is the only one in use
  services.xserver.enable = true;

  # KDE Plasma desktop environment
  services.displayManager.sddm.enable = true;
  services.desktopManager.plasma6.enable = true;

  # Keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # CUPS, for printing
  services.printing.enable = true;

  # Sound through pipewire
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # For JACK applications
    #jack.enable = true;
    # The example session manager, on by default since nothing else is packaged
    #media-session.enable = true;
  };

  users.users.ogadra.packages = with pkgs; [
    kdePackages.kate
  ];

  programs.firefox.enable = true;
}
