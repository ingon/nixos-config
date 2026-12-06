{ config, lib, pkgs, ... }:

let
  curl = lib.getExe pkgs.curl;
  caBundle = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";
in
{
  boot.initrd.systemd = {
    storePaths = [ curl caBundle ];

    contents."/etc/credstore.encrypted/ntfy.cred".source = ./sealed/ntfy.cred;

    services.initrd-ntfy = {
      description = "Publish an early-boot notification";
      wantedBy = [ "initrd.target" ];

      requires = [ "dev-tpmrm0.device" ];
      after = [ "dev-tpmrm0.device" ];

      conflicts = [
        "initrd-switch-root.target"
        "shutdown.target"
      ];

      before = [
        "initrd-switch-root.target"
        "shutdown.target"
      ];

      unitConfig.DefaultDependencies = false;

      serviceConfig = {
        Type = "simple";

        LoadCredentialEncrypted = "ntfy.conf:/etc/credstore.encrypted/ntfy.cred";

        TimeoutStopSec = "1s";
      };

      script = ''
        delay=5

        while true; do
          if code=$(${curl} --disable \
              --config "$CREDENTIALS_DIRECTORY/ntfy.conf" \
              --proto '=https' \
              --cacert ${caBundle} \
              --connect-timeout 5 \
              --max-time 10 \
              --silent \
              --output /dev/null \
              --write-out '%{http_code}' \
              --header 'Title: ${config.networking.hostName}' \
              --header 'Tags: lock' \
              --data-binary 'Server booted.' \
              2>/dev/null) && [[ $code == 2[0-9][0-9] ]]; then
            echo "Notification delivered."
            exit 0
          fi

          /bin/sleep "$delay"
          delay=$((delay * 2))

          if (( delay > 60 )); then
            delay=60
          fi
        done
      '';
    };
  };
}
