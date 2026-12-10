{ pkgs, ... }:
{
  home.packages = [
    pkgs.bitwarden-desktop
    pkgs.claude-code
    pkgs.discord
    pkgs.ghostty
    pkgs.python3
    pkgs.qbittorrent
    pkgs.spotify
  ];

  xdg.configFile."ghostty/config".text = ''
    gtk-titlebar = false
  '';
}
