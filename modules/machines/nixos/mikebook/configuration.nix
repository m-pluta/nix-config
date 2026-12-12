{
  pkgs,
  ...
}:
{
  imports = [ ./hardware-configuration.nix ];

  networking = {
    hostName = "mikebook";
    networkmanager.enable = true;
  };
  users.users.mikey.extraGroups = [ "networkmanager" ];

  # This host asks for the sudo password. The servers do not.
  security.sudo.wheelNeedsPassword = true;

  systemd.user.settings.Manager.DefaultTimeoutStopSec = "10s";

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  # Battery and heat
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;
  services.thermald.enable = true;

  # Fingerprint login and sudo
  services.fprintd.enable = true;

  # Login screen and desktop
  services.displayManager.gdm.enable = true;
  services.xserver.xkb.layout = "gb";
  services.desktopManager.gnome.enable = true;

  # GNOME extensions for mikey
  home-manager.users.mikey.programs.gnome-shell = {
    enable = true;
    extensions = [
      { package = pkgs.gnomeExtensions.tiling-shell; }
      { package = pkgs.gnomeExtensions.tailscale-qs; }
    ];
  };
  # Tailscale control for mikey, for the Tailscale extension
  services.tailscale.extraSetFlags = [ "--operator=mikey" ];

  # Audio
  security.rtkit.enable = true;
  services.pulseaudio.enable = false;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  services.printing.enable = true;
  homelab.motd.enable = false;
  services.mullvad-vpn = {
    enable = true;
    gui.enable = true;
  };

  environment.systemPackages = [
    pkgs.firefox
    pkgs.gparted
    pkgs.wl-clipboard
  ];

  system.stateVersion = "26.05";
}
