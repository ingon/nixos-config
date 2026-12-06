{ config, lib, ... }:
{
  nixpkgs.config.allowUnfree = true;

  nix = {
    settings = {
      trusted-users = [ "@wheel" ];
      experimental-features = [ "nix-command" "flakes" ];
    };
    gc.automatic = true;
    optimise.automatic = true;
  };

  security.sudo.wheelNeedsPassword = false;

  imports = [
    ./neovim.nix
  ];

  programs.fish = {
    enable = true;
    interactiveShellInit = ''
      set fish_greeting # Disable greeting
    '';
  };

  programs.git.enable = true;

  # programs.direnv.enable = true;
  programs.direnv = {
    enable = true;

    # Workaround for https://github.com/nix-community/nix-direnv/issues/786
    direnvrcExtra = lib.optionalString
      (config.programs.direnv.nix-direnv.package.version == "3.2.0")
      ''
        _nix_refresh_gcroots() {
          :
        }
      '';
  };

  warnings = [
    "Review nix-direnv workaround (#786). Current version: ${config.programs.direnv.nix-direnv.package.version}. Check https://github.com/nix-community/nix-direnv/pull/790"
  ];

  services.fwupd.enable = true;
}
