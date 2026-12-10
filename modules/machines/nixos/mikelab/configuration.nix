{
  config,
  inputs,
  pkgs,
  ...
}:
let
  wardrobe = builtins.fromJSON ''"Native King\u2019s Wardrobe"'';
in
{
  imports = [
    ./hardware-configuration.nix
    ./disko.nix
    ./fan-curves.nix
  ];
  networking.hostName = "mikelab";
  networking.hostId = "deadbeef";
  # Pin the onboard I211 by MAC: its PCI-path name shifts when PCIe cards change
  systemd.network.links."10-lan" = {
    matchConfig.PermanentMACAddress = config.homelab.networks.mikelab.lan.mac;
    linkConfig.Name = config.homelab.networks.mikelab.lan.interface;
  };
  wifi = {
    enable = true;
    ssids = [
      wardrobe
      "VM8776666"
      "loopback"
      "ItHurtsWhenIP"
    ];
  };
  system.stateVersion = "25.11";
  boot.supportedFilesystems = [ "zfs" ];
  disko.zfs.enable = true;
  boot.zfs.forceImportRoot = false;
  systemd.services.zfs-import-tank.restartIfChanged = false;
  services.zfs.autoSnapshot = {
    enable = true;
    frequent = 4;
    hourly = 24;
    daily = 7;
    weekly = 4;
    monthly = 12;
  };
  services.iperf3 = {
    enable = true;
    openFirewall = true;
  };
  # AMD GPU
  hardware.graphics.enable = true;
  hardware.amdgpu.initrd.enable = true;
  # Runtime suspend of the headless RX 6800 warns in smu_suspend and leaves it unable to probe after the next reset
  boot.kernelParams = [ "amdgpu.runpm=0" ];
  # NVIDIA GPU
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.nvidia = {
    # Pascal predates the open kernel modules, which need Turing or newer
    open = false;
    package = config.boot.kernelPackages.nvidiaPackages.legacy_580;
    # Keeps the driver initialised with no display client attached
    nvidiaPersistenced = true;
    nvidiaSettings = false;
  };
  # Fan headers: mainline it87 doesn't support the board's IT8688E
  boot.extraModulePackages = [
    (config.boot.kernelPackages.it87.overrideAttrs (old: {
      postInstall = (old.postInstall or "") + ''
        cd $out/lib/modules/*/
        mkdir updates
        mv kernel/drivers/hwmon/it87.ko updates/
      '';
    }))
  ];
  boot.kernelModules = [ "it87" ];
  # Gigabyte's ACPI claims the chip's I/O ports, which otherwise blocks the driver
  boot.extraModprobeConfig = "options it87 ignore_resource_conflict=1";
  zramSwap.enable = true;
  services.udisks2.enable = true;
  environment.systemPackages = with pkgs; [
    libva-utils
    nvtopPackages.full
    rocmPackages.rocm-smi
  ];

  age.secrets.traces-forgejo-token.file = "${inputs.secrets}/services/traces/forgejo-token.age";

  homelab = {
    enable = true;
    description = "Primary server hosting storage and the self-hosted services";
    timeZone = "Europe/London";
    groups.media = 15000;
    tailscale.enable = true;
    postgres = {
      enable = true;
      version = 17;
    };
    cloudflared = {
      enable = true;
      tunnelId = "7a16d95b-031d-483f-befa-d8fdc081fe5c";
    };
    samba = {
      enable = true;
      shares.Media = {
        path = "/tank/media/library";
        readOnly = true;
      };
      shares.Import = {
        path = "/tank/import";
      };
    };
    monitoring.exporters = {
      smartctl.enable = true;
      zfs.enable = true;
    };
    services = {
      forgejo = {
        enable = true;
        port = 3001;
      };
      jellyfin.enable = true;
      sabnzbd.enable = true;
      deluge.enable = true;
      sonarr.enable = true;
      radarr.enable = true;
      bazarr.enable = true;
      prowlarr.enable = true;
      seerr.enable = true;
      immich = {
        enable = true;
        mediaDir = "/tank/photos";
      };
      vaultwarden.enable = true;
      paperless.enable = true;
      nextcloud.enable = true;
      navidrome = {
        enable = true;
        mediaDir = "/tank/media/library/music";
      };
      miniflux = {
        enable = true;
        port = 8067;
      };
      microbin = {
        enable = true;
        port = 8069;
      };
      attic = {
        enable = true;
        port = 8070;
      };
      ntfy.enable = true;
      changedetection.enable = true;
      forgejo-runner = {
        enable = true;
        uuid = "04b05115-7b1c-4cec-bce9-02a969634130";
      };
      audiobookshelf.enable = true;
      traces = {
        enable = true;
        perfetto.enable = true;
        speedscope.enable = true;
        forgejo = {
          enable = true;
          tokenFile = config.age.secrets.traces-forgejo-token.path;
        };
      };
      lidarr.enable = true;
      grafana.enable = true;
      victoriametrics = {
        enable = true;
        targets.mikelab.exporters = [
          "node"
          "systemd"
          "smartctl"
          "zfs"
        ];
        targets.mikeway.exporters = [
          "node"
          "systemd"
        ];
      };
    };
  };

  systemd.tmpfiles.rules =
    let
      mediaDir = "d /tank/media";
      perms = "2775 root media - -";
    in
    [
      "d /tank/import ${perms}"
      "${mediaDir} ${perms}"
      "${mediaDir}/torrents ${perms}"
      "${mediaDir}/torrents/movies ${perms}"
      "${mediaDir}/torrents/shows ${perms}"
      "${mediaDir}/torrents/music ${perms}"
      "${mediaDir}/torrents/books ${perms}"
      "${mediaDir}/usenet ${perms}"
      "${mediaDir}/usenet/incomplete ${perms}"
      "${mediaDir}/usenet/complete ${perms}"
      "${mediaDir}/usenet/complete/movies ${perms}"
      "${mediaDir}/usenet/complete/shows ${perms}"
      "${mediaDir}/usenet/complete/music ${perms}"
      "${mediaDir}/usenet/complete/books ${perms}"
      "${mediaDir}/library ${perms}"
      "${mediaDir}/library/movies ${perms}"
      "${mediaDir}/library/shows ${perms}"
      "${mediaDir}/library/music ${perms}"
      "${mediaDir}/library/books ${perms}"
    ];
}
