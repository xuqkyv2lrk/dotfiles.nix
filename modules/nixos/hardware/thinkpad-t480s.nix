{ pkgs, ... }:
{
  # Disable IR camera — not functional on Linux and presents an unnecessary surface
  services.udev.extraRules = ''
    SUBSYSTEM=="usb", ATTRS{idVendor}=="04f2", ATTRS{idProduct}=="b615", ATTR{authorized}="0"
  '';

  # Intel UHD 620 only; this unit has no MX150.
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = [ pkgs.intel-media-driver ];
  };

  environment.sessionVariables.LIBVA_DRIVER_NAME = "iHD";

  # Firmware drops the package power limit far too early on 8th-gen ThinkPads;
  # throttled rewrites it. Coexists with power-profiles-daemon from laptop.nix.
  services.throttled.enable = true;

  # BIOS and Thunderbolt controller updates via LVFS.
  services.fwupd.enable = true;
}
