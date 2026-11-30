{
  config,
  inputs,
  lib,
  ...
}:
{
  nix = {
    # Each flake input is also a registry entry and a legacy channel.
    registry = lib.mkForce (lib.mapAttrs (_: value: { flake = value; }) inputs);
    nixPath = lib.mkForce (
      lib.mapAttrsToList (key: value: "${key}=${value.to.path}") config.nix.registry
    );

    settings = {
      auto-optimise-store = true;
      sandbox = true;
      max-jobs = 8;
      cores = 0;
      builders-use-substitutes = true;

      extra-substituters = [
        "https://nix-community.cachix.org"
        "https://cache.ngi0.nixos.org"
      ];
      extra-trusted-public-keys = [
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "cache.ngi0.nixos.org-1:KqH5CBLNSyX184S9BKZJo1LxrxJ9ltnY2uAs5c/f1MA="
      ];
    };

    # nh clean removes old generations on this host.
    gc.automatic = lib.mkForce false;
    optimise.dates = lib.mkForce [ "weekly" ];

    distributedBuilds = true;
    daemonCPUSchedPolicy = "idle";
    daemonIOSchedClass = "idle";
  };
}
