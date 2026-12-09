{
  lib,
  self,
  ...
}:
let
  entries = builtins.attrNames (builtins.readDir ./.);
  hostNames = builtins.filter (dir: builtins.pathExists (./. + "/${dir}/configuration.nix")) entries;

  hostMeta =
    name:
    let
      meta = import (./. + "/${name}/meta.nix");
    in
    assert lib.assertOneOf "deployment of ${name}" meta.deployment [
      "push"
      "pull"
      "manual"
    ];
    meta;

  commonModules = [
    # Flake inputs
    self.inputs.agenix.nixosModules.default
    self.inputs.autoaspm.nixosModules.default
    self.inputs.disko.nixosModules.disko
    self.inputs.disko-zfs.nixosModules.default
    self.inputs.home-manager.nixosModules.home-manager

    # Local modules
    (./. + "/_common/default.nix")
    ../../homelab
    ../../misc/wifi
    ../../users/mikey
    ../../users/root
  ];

  # Every hostname a host serves, from its routes, so split DNS can point each name at
  # the host that serves it. Hosts read each other's routes, which never depend on DNS.
  splitDnsRecords = {
    homelab.splitDns.records = lib.mkMerge (
      lib.concatMap (
        host:
        lib.mapAttrsToList (
          url: r:
          lib.genAttrs ([ url ] ++ r.serverAliases ++ lib.optional (r.shortcut != null) r.shortcut) (_: host)
        ) self.nixosConfigurations.${host}.config.homelab.ingress.routes
      ) hostNames
    );
  };

  # The services that are enabled on any host, with their settings from that host
  allHostsServices = {
    homelab.allHosts.services = lib.mkMerge (
      map (
        host: lib.filterAttrs (_: s: s.enable) self.nixosConfigurations.${host}.config.homelab.services
      ) hostNames
    );
  };

  homeManagerCfg = {
    home-manager.useGlobalPkgs = false;
    home-manager.useUserPackages = false;
    home-manager.backupFileExtension = "bak";
    home-manager.extraSpecialArgs = {
      inherit (self) inputs;
    };
  };
in
{
  _module.args.hostMeta = lib.genAttrs hostNames hostMeta;

  flake.nixosConfigurations = lib.genAttrs hostNames (
    name:
    let
      meta = hostMeta name;
    in
    self.inputs.nixpkgs.lib.nixosSystem {
      specialArgs = {
        inherit (self) inputs;
        keys = import "${self.inputs.secrets}/keys.nix";
        self = {
          nixosModules = self.nixosModules;
        };
      };
      modules =
        commonModules
        ++ lib.optional (meta.deployment == "push") ../../users/deploy
        ++ lib.optional (meta.deployment == "pull") ../../misc/comin
        ++ [
          (./. + "/${name}/configuration.nix")
          homeManagerCfg
          splitDnsRecords
          allHostsServices
        ];
    }
  );
}
