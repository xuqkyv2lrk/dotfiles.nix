{ pkgs, ... }:
{
  # Intel UHD 620 only. The MX150 (GP108M) is switched off: its last driver
  # branch is legacy_580 and nothing on this machine needs the GPU.
  boot.blacklistedKernelModules = [ "nouveau" "nvidia" "nvidia_drm" "nvidia_modeset" ];

  services.udev.extraRules = ''
    # Disable IR camera — not functional on Linux and presents an unnecessary surface
    SUBSYSTEM=="usb", ATTRS{idVendor}=="04f2", ATTRS{idProduct}=="b615", ATTR{authorized}="0"

    # Drop every NVIDIA PCI function at boot; power/control=auto first lets the
    # parent bridge runtime-suspend the card into D3cold once it is removed.
    ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x03[0-9]*", ATTR{power/control}="auto", ATTR{remove}="1"
  '';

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
