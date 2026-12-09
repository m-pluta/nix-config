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

  boot.loader.systemd-boot.netbootxyz.enable = true;
  swapDevices = [
    {
      device = "/swapfile";
      size = 32 * 1024;
    }
  ];

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  # Battery and heat
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;
  services.thermald.enable = true;

  # Login screen and desktop
  services.displayManager.gdm.enable = true;
  services.xserver.xkb.layout = "gb";
  programs.niri.enable = true;
  programs.firefox.enable = true;

  # Shell
  programs.direnv.enable = true;
  programs.starship.enable = true;
  programs.fzf = {
    keybindings = true;
    fuzzyCompletion = true;
  };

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
  services.tailscale.enable = true;
  homelab.services.ntfy.failedUnitAlerts.enable = false;
  services.mullvad-vpn = {
    enable = true;
    gui.enable = true;
  };

  environment.systemPackages = [
    pkgs.age
    pkgs.bitwarden-desktop
    pkgs.chezmoi
    pkgs.claude-code
    pkgs.discord
    pkgs.fd
    pkgs.forgejo-cli
    pkgs.ghostty
    pkgs.git
    pkgs.gparted
    pkgs.noctalia
    pkgs.python3
    pkgs.qbittorrent
    pkgs.spotify
    pkgs.unzip
    pkgs.vim
    pkgs.wl-clipboard
    pkgs.zellij
  ];

  home-manager.users.mikey = {
    xdg.configFile."ghostty/config".text = ''
      gtk-titlebar = false
    '';
  };

  system.stateVersion = "26.05";
}
