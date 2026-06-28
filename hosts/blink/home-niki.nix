{ pkgs, ... }:
{
  home.username = "niki";
  home.homeDirectory = "/home/niki";
  home.stateVersion = "26.05";

  programs.home-manager.enable = true;

  imports = [
    ../../modules/home
  ];

  ingon.home-modules.helix.package = pkgs.unstable.helix;
}
