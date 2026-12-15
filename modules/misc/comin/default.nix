# Update this host from the main branch of nix-config.
{
  config,
  inputs,
  keys,
  lib,
  pkgs,
  ...
}:
let
  forge = "git.${config.homelab.mainDomain}";
  key = "/etc/ssh/ssh_host_ed25519_key";

  patches = map (name: ./patches + "/${name}") (
    lib.attrNames (
      lib.filterAttrs (name: type: type == "regular" && lib.hasSuffix ".patch" name) (
        builtins.readDir ./patches
      )
    )
  );

  # The imports need this source, and `pkgs` is not available in them.
  src = inputs.nixpkgs.legacyPackages.x86_64-linux.applyPatches {
    name = "comin-patched";
    src = inputs.comin;
    inherit patches;
  };
in
{
  imports = [ (lib.modules.importApply (src + "/nix/module.nix") { self.packages = { }; }) ];

  services.comin = {
    enable = true;
    package = pkgs.callPackage (src + "/nix/package.nix") { };
    remotes = [
      {
        name = "origin";
        url = "ssh://forgejo@${forge}/mikey/nix-config.git";
        branches.main.name = "main";
        poller.period = 900;
        # Fetch on each push. The Forgejo webhook publishes it with the push tag.
        subscriber.url = "https://${config.homelab.services.ntfy.url}/nix-config/sse?tags=push";
        auth = {
          username = "forgejo";
          ssh_deploy_key_path = key;
          ssh_known_hosts_path = "/etc/ssh/ssh_known_hosts";
        };
      }
    ];
    # Notifications on hosts with a desktop
    desktop = {
      enable = config.services.graphical-desktop.enable;
      notifications = {
        started = false;
        suspend = false;
      };
    };
  };

  # Access to the secrets input for root
  systemd.services.comin.path = [ pkgs.gitMinimal ];
  programs.ssh = {
    knownHosts.${forge}.publicKey = keys.hosts.mikelab;
    extraConfig = ''
      Match host ${forge} localuser root
        IdentityFile ${key}
    '';
  };
}
