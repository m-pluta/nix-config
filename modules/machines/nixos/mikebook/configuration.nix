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
  # No mDNS on the Wi-Fi
  services.avahi.openFirewall = false;

  # GNOME extensions and hotkeys for mikey
  home-manager.users.mikey =
    { lib, ... }:
    let
      inherit (lib.hm.gvariant) mkEmptyArray type;
      noKeys = mkEmptyArray type.string;
      mediaKeys = "org/gnome/settings-daemon/plugins/media-keys";
      # Custom hotkeys: name, key and command
      customKeys = [
        {
          name = "Ghostty";
          binding = "<Alt>t";
          command = "ghostty";
        }
        {
          name = "Firefox";
          binding = "<Alt>w";
          command = "firefox";
        }
        {
          name = "Discord";
          binding = "<Alt>d";
          command = "discord";
        }
        {
          name = "Spotify";
          binding = "<Alt>s";
          command = "spotify";
        }
        {
          name = "Flameshot area";
          binding = "<Shift><Super>s";
          command = "flameshot gui -d 0";
        }
        {
          name = "Flameshot full screen";
          binding = "Print";
          command = "flameshot full -c -d 0";
        }
      ];
      customPath = i: "/${mediaKeys}/custom-keybindings/custom${toString i}/";
    in
    {
      programs.gnome-shell = {
        enable = true;
        extensions = [ { package = pkgs.gnomeExtensions.tailscale-qs; } ];
      };
      dconf.settings = {
        ${mediaKeys} = {
          custom-keybindings = lib.imap0 (i: _: customPath i) customKeys;
          home = [ "<Alt>f" ];
          screensaver = [ "<Alt>Escape" ];
        };
        "org/gnome/desktop/wm/keybindings" = {
          close = [ "<Alt>q" ];
          # Free Alt+Escape for the lock screen
          cycle-windows = noKeys;
          cycle-windows-backward = noKeys;
        };
        # Allow volume up to 150%
        "org/gnome/desktop/sound".allow-volume-above-100-percent = true;
        # Free Print for Flameshot
        "org/gnome/shell/keybindings".show-screenshot-ui = noKeys;
      }
      // lib.listToAttrs (
        lib.imap0 (i: key: {
          name = lib.removePrefix "/" (lib.removeSuffix "/" (customPath i));
          value = key;
        }) customKeys
      );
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
    pkgs.flameshot
    pkgs.gparted
    pkgs.wl-clipboard
  ];

  system.stateVersion = "26.05";
}
