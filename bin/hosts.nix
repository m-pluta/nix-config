# Every host of a checkout with its deployment, as an attribute set.
# A host is a folder in modules/machines/nixos with a configuration.nix, as in the flake.
{ dir }:
let
  hostsDir = /. + dir + "/modules/machines/nixos";
  hosts = builtins.filter (name: builtins.pathExists (hostsDir + "/${name}/configuration.nix")) (
    builtins.attrNames (builtins.readDir hostsDir)
  );
in
builtins.listToAttrs (
  map (name: {
    inherit name;
    value = (import (hostsDir + "/${name}/meta.nix")).deployment;
  }) hosts
)
