{ pkgs, lib, ... }:
{
  home.username = "niki";
  home.homeDirectory = "/home/niki";
  home.stateVersion = "24.05";

  programs.home-manager.enable = true;

  # configuration follows
  home.packages = [
    pkgs.opvaultfx
    pkgs.authenticator
    pkgs.unstable.gajim
    pkgs.obsidian
    pkgs.android-tools
    pkgs.peerunlock
  ];

  imports = [
    ../../modules/home
  ];

  ingon.home-modules.neovim.enableVimgo = true;
  ingon.home-modules.helix.package = pkgs.unstable.helix;
  ingon.home-modules.helix.enableGo = true;

  dconf.settings = {
    "org/gnome/desktop/interface" = {
      monospace-font-name = "MesloLGM Nerd Font Mono 10";
      color-scheme = "prefer-dark";
      scaling-factor = lib.gvariant.mkUint32 2;
      # text-scaling-factor = 0.8;
      show-battery-percentage = true;
    };
    "org/gnome/settings-daemon/plugins/color" = {
      night-light-enabled = true;
      night-light-schedule-automatic = true;
      night-light-temperature = lib.gvariant.mkUint32 3700;
    };
  };

  services.syncthing.enable = true;
}
