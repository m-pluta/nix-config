{ ... }:
{
  # Rex CLI and terminfo, plus a per-user Rex server as a systemd user service
  programs.rex.enable = true;
  services.rex.enable = true;
}
