{ pkgs, ... }:

let
  interface = "wlp22s0f0u12";
  deviceUnit = "sys-subsystem-net-devices-${interface}.device";
in
{
  boot.initrd = {
    kernelModules = [ "8852bu" ];

    secrets."/etc/initrd-wifi.conf" = "/etc/secrets/initrd/guest-wifi.conf";

    services.resolved.enable = true;

    systemd = {
      storePaths = [ pkgs.wpa_supplicant ];

      network = {
        enable = true;
        wait-online.enable = false;

        networks."10-initrd-wifi" = {
          matchConfig.Name = interface;
          networkConfig.DHCP = "yes";
          linkConfig.RequiredForOnline = "no";
        };
      };

      services.initrd-wifi = {
        description = "Connect to guest Wi-Fi in initrd";
        wantedBy = [ "initrd.target" ];
        bindsTo = [ deviceUnit ];
        after = [ deviceUnit ];

        conflicts = [
          "shutdown.target"
          "initrd-switch-root.target"
        ];

        before = [
          "shutdown.target"
          "initrd-switch-root.target"
        ];

        unitConfig = {
          DefaultDependencies = false;
          JobTimeoutSec = "30s";
        };

        serviceConfig = {
          Type = "simple";
          ExecStart = "${pkgs.wpa_supplicant}/bin/wpa_supplicant -i ${interface} -c /etc/initrd-wifi.conf";
        };
      };
    };

    services.peerunlock = {
      enable = true;

      target = "luks-d4197bce-27f2-4264-bc8e-82df6f438ea1";
      identityFile = "/etc/peerunlock/identity";

      authorizedPeers = {
        fw = "5268a53f02a5c7056dfc89248f45b7f64a4eb10d4176b8c54f5d966784f88933";
        p9 = "fbd4f75dffcf59d6612daaf6bd41500a6e059a4d18dd16e66bd69561cb98eb5d";
      };
    };
  };
}

