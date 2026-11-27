# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/system
  ];

  zramSwap = {
    enable = true;
    algorithm = "lz4";
    memoryPercent = 50;
    priority = 100;
  };

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 3;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernel.sysctl = { "vm.swappiness" = 100; };
  boot.kernelParams = [ "zswap.enabled=0" ];

  networking.hostName = "fw"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;

  # see https://github.com/tailscale/tailscale/issues/4432#issuecomment-1112819111
  networking.firewall.checkReversePath = "loose";

  # Set your time zone.
  time.timeZone = "America/New_York";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  i18n.extraLocales = [ "bg_BG.UTF-8/UTF-8" ];

  # Enable the X11 windowing system.
  services.xserver.enable = true;

  # Enable the GNOME Desktop Environment.
  # services.displayManager.gdm.enable = true;
  # services.desktopManager.gnome.enable = true;
  # services.desktopManager.gnome.extraGSettingsOverrides = ''
  #   [org.gnome.mutter]
  #   experimental-features=['scale-monitor-framebuffer', 'xwayland-native-scaling']
  # '';
  # programs.dconf.profiles.users.databases = [{
  #   settings = {
  #     "org/gnome/mutter" = {
  #       experimental-features = [
  #         "scale-monitor-framebuffer" # Enables fractional scaling (125% 150% 175%)
  #         "variable-refresh-rate" # Enables Variable Refresh Rate (VRR) on compatible displays
  #         "xwayland-native-scaling" # Scales Xwayland applications to look crisp on HiDPI screens
  #         "autoclose-xwayland" # automatically terminates Xwayland if all relevant X11 clients are gone
  #       ];
  #     };
  #   };
  # }];

  # Enable KDE
  # services.desktopManager.plasma6.enable = true;
  # services.displayManager.sddm.enable = true;
  # services.displayManager.sddm.wayland.enable = true;

  # Enable Cinnamon
  services.xserver.desktopManager.cinnamon.enable = true;
  services.xserver.displayManager.lightdm.enable = true;
  services.xserver.desktopManager.cinnamon.extraGSettingsOverrides = ''
    [org.cinnamon.muffin]
    experimental-features=['scale-monitor-framebuffer', 'x11-randr-fractional-scaling']
  '';

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    #jack.enable = true;

    # use the example session manager (no others are packaged yet so this is enabled by default,
    # no need to redefine it in your config for now)
    #media-session.enable = true;
  };

  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.niki = {
    isNormalUser = true;
    description = "Niki";
    extraGroups = [ "networkmanager" "wheel" "adbusers" ];
    shell = pkgs.fish;
  };

  # programs.adb.enable = true;

  # Install firefox.
  programs.firefox.enable = true;

  programs.localsend.enable = true;

  programs.gnupg.agent = {
    enable = true;
    pinentryPackage = pkgs.pinentry-curses;
  };

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    gnome-tweaks
  ];

  fonts.packages = with pkgs; [
    nerd-fonts.meslo-lg
  ];

  services.fprintd = {
    enable = true;
  };

  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };

  services.tailscale = {
    enable = true;
    useRoutingFeatures = "client";
  };

  services.restic.backups.syncthing = {
    repositoryFile = "/var/lib/restic/repository";
    passwordFile = "/var/lib/restic/password";
    environmentFile = "/var/lib/restic/aws.env";

    dynamicFilesFrom = ''
      cat /var/lib/restic/paths
    '';

    initialize = true;
    createWrapper = true;

    pruneOpts = [
      "--keep-within 2d"
      "--keep-daily 7"
      "--keep-weekly 4"
      "--keep-monthly 12"
      "--keep-yearly 5"
    ];

    timerConfig = {
      OnCalendar = "*-*-* 00,08,16:00:00";
      Persistent = true;
      RandomizedDelaySec = "15m";
    };
  };

  systemd.services.restic-backup-failure-ntfy = {
    description = "Notify via ntfy when Syncthing restic backup fails";

    serviceConfig = {
      Type = "oneshot";
    };

    script = ''
      topic="$(${pkgs.coreutils}/bin/cat /var/lib/restic/ntfy-topic)"

      ${pkgs.curl}/bin/curl \
        --fail \
        --silent \
        --show-error \
        -H "Title: Restic backup failed" \
        -H "Priority: high" \
        -H "Tags: warning,floppy_disk" \
        -d "Syncthing restic backup failed on fw. Check restic-backups-syncthing.service." \
        "https://ntfy.sh/$topic"
    '';
  };

  systemd.services.restic-backups-syncthing = {
    unitConfig.OnFailure = "restic-backup-failure-ntfy.service";
  };

  boot.kernel.sysctl."net.core.rmem_max" = 7500000;
  boot.kernel.sysctl."net.core.wmem_max" = 7500000;

  system.stateVersion = "24.05";
}
