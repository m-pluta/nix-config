{
  lib,
  pkgs,
  config,
  inputs,
  keys,
  ...
}:
let
  service = "forgejo-runner";
  hl = config.homelab;
  cfg = hl.services.${service};

  # Names each host serves, from split DNS.
  namesOf = host: lib.attrNames (lib.filterAttrs (_: h: h == host) hl.splitDns.records);
  # The LAN address of a host, or its tailnet address when it has no LAN
  addressOf =
    host:
    let
      net = hl.networks.${host};
    in
    (if net.lan != null then net.lan else net.mesh).v4;

  # One homelab.conf entry: every name a host serves, at its LAN address.
  sshConfigEntry =
    host: "Host " + toString ([ host ] ++ namesOf host) + "\n  HostName " + addressOf host + "\n";

  # One known_hosts line: every name and address a host's key is known by.
  knownHostsLine =
    host: key:
    lib.concatStringsSep "," (
      [
        host
        (addressOf host)
      ]
      ++ namesOf host
    )
    + " "
    + key
    + "\n";

  # Where job containers find the homelab hosts' addresses and host keys.
  sshConfigDir = "forgejo-runner/ssh";
  sshMounts = {
    "/etc/${sshConfigDir}/homelab.conf" = "/etc/ssh/ssh_config.d/homelab.conf";
    "/etc/${sshConfigDir}/known_hosts" = "/etc/ssh/ssh_known_hosts";
  };
in
{
  options.homelab.services.${service} = {
    enable = lib.mkEnableOption "the Forgejo Actions runner";
    uuid = lib.mkOption {
      type = lib.types.str;
      description = "UUID of the runner, as registered in Forgejo.";
    };
    monitoredServices = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [
        "forgejo-runner-default.service"
      ];
    };
  };
  config = lib.mkIf cfg.enable {
    age.secrets.forgejo-runner-token.file = "${inputs.secrets}/services/forgejo/${cfg.uuid}/token.age";

    environment.etc = {
      "${sshConfigDir}/homelab.conf".text = lib.concatMapStrings sshConfigEntry (
        lib.attrNames keys.hosts
      );
      "${sshConfigDir}/known_hosts".text = lib.concatStrings (
        lib.mapAttrsToList knownHostsLine keys.hosts
      );
    };

    # Job containers' conmon scopes, which otherwise hold up shutdown for the default 90s.
    systemd.units."libpod-conmon-.scope" = {
      overrideStrategy = "asDropin";
      text = ''
        [Scope]
        TimeoutStopSec=10s
      '';
    };

    # Deploy jobs run in this runner, so a switch must not stop it.
    # Restart it by hand to apply a new runner config.
    systemd.services.forgejo-runner-default.restartIfChanged = false;

    virtualisation.podman.enable = true;
    # Job containers deploy to this host over its own LAN address. Each job gets its own
    # Podman network, so the rule covers every Podman bridge.
    networking.firewall.interfaces."podman+".allowedTCPPorts = [ 22 ];
    services.forgejo-runner = {
      instances.default = {
        enable = true;
        secrets.server.connections.default.token_url = config.age.secrets.forgejo-runner-token.path;
        hostPackages = with pkgs; [
          bash
          coreutils
          curl
          gawk
          gitMinimal
          gnused
          nix
          wget
        ];
        settings = {
          server.connections.default = {
            url = "https://${hl.services.forgejo.url}";
            inherit (cfg) uuid;
          };
          runner.labels = [
            "buildah:docker://git.mpluta.dev/mikey/buildah:latest"
            "nix:docker://git.mpluta.dev/mikey/nix:latest"
            "native:host"
          ];
          runner.capacity = 12;
          runner.envs = {
            ATTIC_URL = "https://${hl.services.attic.url}";
            ATTIC_CACHE = hl.services.attic.cache;
            FORGEJO_HOST = hl.services.forgejo.url;
          };
          # Keep the Nix store and the Nix cache (evaluation and fetcher caches)
          # across jobs. A named volume is seeded from the image on first use, so
          # image updates need `podman volume rm nix-store`.
          # The runner drops every volume that is not listed in valid_volumes.
          container = {
            options = lib.concatStringsSep " " (
              [
                "--device /dev/fuse"
                "-v nix-store:/nix"
                "-v nix-cache:/root/.cache/nix"
              ]
              ++ lib.mapAttrsToList (source: target: "-v ${source}:${target}:ro") sshMounts
            );
            valid_volumes = [
              "nix-store"
              "nix-cache"
            ]
            ++ lib.attrNames sshMounts;
            # Labels point at :latest, so pull every time to pick up new releases.
            force_pull = true;
          };
        };
      };
    };
  };
}
