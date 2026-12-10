{ pkgs, ... }:

let
  interface = "wlo1";
  deviceUnit = "sys-subsystem-net-devices-${interface}.device";
  tpmUnit = "dev-tpmrm0.device";
in
{
  boot.kernelParams = [ "systemd.credentials_boot_policy=strict" ];

  boot.initrd = {
    kernelModules = [ "iwlwifi" "iwlmvm" "ccm" "ctr" ];

    extraFirmwarePaths = [ "iwlwifi-so-a0-hr-b0-89.ucode" ];

    services.resolved.enable = true;

    systemd = {
      tpm2.enable = true;

      contents = {
        "/etc/credstore.encrypted/identity.cred".source = ./sealed/identity.cred;
        "/etc/credstore.encrypted/wifi.cred".source = ./sealed/wifi.cred;
      };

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
        requires = [ tpmUnit ];
        after = [ deviceUnit tpmUnit ];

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
          LoadCredentialEncrypted = "wifi.conf:/etc/credstore.encrypted/wifi.cred";
          ExecStart = "${pkgs.wpa_supplicant}/bin/wpa_supplicant -i ${interface} -c %d/wifi.conf";
        };
      };

      services.peerunlock = {
        requires = [ tpmUnit ];
        after = [ tpmUnit ];

        serviceConfig.LoadCredentialEncrypted = "identity:/etc/credstore.encrypted/identity.cred";
      };
    };

    services.peerunlock = {
      enable = true;

      target = "luks-e4abce72-7885-409c-9358-d53176481adf";

      runtimeIdentityFile = "/run/credentials/peerunlock.service/identity";

      authorizedPeers = {
        fw = "5268a53f02a5c7056dfc89248f45b7f64a4eb10d4176b8c54f5d966784f88933";
        p9 = "fbd4f75dffcf59d6612daaf6bd41500a6e059a4d18dd16e66bd69561cb98eb5d";
      };
    };
  };
}

