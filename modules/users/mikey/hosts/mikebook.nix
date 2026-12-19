{ pkgs, ... }:
{
  home.packages = [
    pkgs.bitwarden-desktop
    pkgs.discord
    pkgs.ghostty
    pkgs.python3
    pkgs.qbittorrent
    pkgs.spotify
  ];
}
