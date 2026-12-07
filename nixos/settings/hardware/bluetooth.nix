{ ... }:
{
  hardware.bluetooth = {
    enable = true;
    # The adapter stays down until something powers it; without this bluetoothctl has no device to talk to
    powerOnBoot = true;
  };
}
