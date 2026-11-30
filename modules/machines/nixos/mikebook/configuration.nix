{
  lib,
  pkgs,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ./desktop.nix
    ./fonts.nix
    ./nix.nix
    ./power.nix
    ./programs.nix
  ];

  networking = {
    hostName = "mikebook";
    hostId = "01afcada";
    networkmanager.enable = true;
    nftables.enable = true;
  };

  boot.kernelPackages = pkgs.linuxPackages_latest;

  # This host asks for the sudo password. The servers do not.
  security.sudo.wheelNeedsPassword = lib.mkForce true;

  # This host has no ZFS pool.
  disko.zfs.enable = lib.mkForce false;

  users.users.mikey = {
    description = "Michal Pluta";
    extraGroups = [ "networkmanager" ];
  };

  home-manager.users.mikey.imports = [ ./home ];

  system.stateVersion = "25.05";
}
