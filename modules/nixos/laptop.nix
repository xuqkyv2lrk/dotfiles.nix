{ lib, pkgs, ... }:
let
  powerProfileAuto = pkgs.writeShellApplication {
    name = "power-profile-auto";
    runtimeInputs = [ pkgs.power-profiles-daemon pkgs.coreutils ];
    text = builtins.readFile ./scripts/power_profile_auto.sh;
  };
in
{
  services.power-profiles-daemon.enable = true;

  # performance on AC, balanced on battery, power-saver at 20% or below.
  # power-saver is too harsh as the battery default on Intel (EPP "power" pins
  # the T480s at 900 MHz). Plug events trigger it at once; the timer catches the
  # battery crossing 20%, which sends no reliable uevent.
  systemd.services.power-profile-auto = {
    description = "Pick the power profile from AC and battery state";
    after = [ "power-profiles-daemon.service" ];
    wants = [ "power-profiles-daemon.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = lib.getExe powerProfileAuto;
    };
  };

  systemd.timers.power-profile-auto = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "20s";
      OnUnitActiveSec = "1min";
    };
  };

  # Matches any mains supply since the AC node name differs per vendor (AC, AC0, ACAD, ADP1)
  services.udev.extraRules = ''
    SUBSYSTEM=="power_supply", ATTR{type}=="Mains", RUN+="${pkgs.systemd}/bin/systemctl start --no-block power-profile-auto.service"
  '';

  services.logind.settings.Login = {
    HandleLidSwitch = "suspend";
    HandleLidSwitchExternalPower = "ignore";
    HandleLidSwitchDocked = "ignore";
  };

  hardware.bluetooth.powerOnBoot = lib.mkDefault false;

  boot.kernelParams = [ "mem_sleep_default=deep" ];

  powerManagement.powerDownCommands = ''
    for hub in /sys/bus/usb/devices/usb*/power/wakeup; do
      echo enabled > "$hub"
    done
  '';

  powerManagement.resumeCommands = ''
    touch /tmp/niri_just_resumed
  '';
}
