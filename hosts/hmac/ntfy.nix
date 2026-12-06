{ config, lib, pkgs, ... }:

let
  curl = lib.getExe pkgs.curl;
  caBundle = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";
in
{
  boot.initrd.secrets."/etc/ntfy.conf" = "/etc/secrets/initrd/ntfy.conf";

  boot.initrd.systemd = {
    storePaths = [ curl caBundle ];

    services.initrd-ntfy = {
      description = "Publish an early-boot notification";
      wantedBy = [ "initrd.target" ];

      conflicts = [
        "initrd-switch-root.target"
        "shutdown.target"
      ];

      before = [
        "initrd-switch-root.target"
        "shutdown.target"
      ];

      requires = [ "initrd-nixos-copy-secrets.service" ];
      after = [ "initrd-nixos-copy-secrets.service" ];

      unitConfig.DefaultDependencies = false;

      serviceConfig = {
        Type = "simple";

        TimeoutStopSec = "1s";
      };

      script = ''
        delay=5

        while true; do
          if code=$(${curl} --disable \
              --config "/etc/ntfy.conf" \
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
