{ pkgs, ... }:
{
  imports = [
    ./modules/base.nix
    ./modules/noctalia.nix
    ./modules/river.nix
  ];

  home.packages = [ pkgs.stremio-linux-shell ]; # unfree

  home.username = "lqnw3c";
  home.homeDirectory = "/home/lqnw3c";

  # Set once at install time — do not change after initial activation.
  home.stateVersion = "25.05";
}
