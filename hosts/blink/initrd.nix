{ pkgs, ... }:

let
  interface = "wlo1";
  deviceUnit = "sys-subsystem-net-devices-${interface}.device";
in
{
  boot.initrd = {
    kernelModules = [ "iwlwifi" "iwlmvm" ];

    secrets."/etc/initrd-wifi.conf" = "/etc/secrets/initrd/guest-wifi.conf";
    secrets."/etc/peerunlock/identity.key" = "/etc/peerunlock/identity.key";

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

      target = "luks-e4abce72-7885-409c-9358-d53176481adf";
      runtimeIdentityFile = "/etc/peerunlock/identity.key";

      authorizedPeers = {
        fw = "5268a53f02a5c7056dfc89248f45b7f64a4eb10d4176b8c54f5d966784f88933";
      };
    };
  };
}

