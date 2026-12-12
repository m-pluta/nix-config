{
  lib,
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
  # Send Tailscale traffic around the Mullvad tunnel
  systemd.services.mullvad-exclude-tailscale =
    let
      nft = lib.getExe pkgs.nftables;
      ip = "${pkgs.iproute2}/bin/ip";
      tsRule = "priority 5207 fwmark 0x80000/0xff0000 lookup main";
      mark = "ct mark set 0x00000f41 meta mark set 0x6d6f6c65";
      rules = pkgs.writeText "mullvad-exclude-tailscale.nft" ''
        table inet mullvad-exclude-tailscale
        delete table inet mullvad-exclude-tailscale
        table inet mullvad-exclude-tailscale {
          chain outgoing {
            type route hook output priority -100; policy accept;
            ip daddr 100.64.0.0/10 ${mark};
            ip6 daddr fd7a:115c:a1e0::/48 ${mark};
            meta mark & 0x00ff0000 == 0x00080000 ct mark set 0x00000f41;
          }
          chain incoming {
            type filter hook input priority -100; policy accept;
            iifname "tailscale0" ${mark};
          }
        }
      '';
    in
    {
      description = "Send Tailscale traffic around the Mullvad tunnel";
      wantedBy = [ "multi-user.target" ];
      before = [ "mullvad-daemon.service" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = [
          "${nft} -f ${rules}"
          # Tailscale packets use the main table before the Mullvad rule
          "-${ip} rule del ${tsRule}"
          "${ip} rule add ${tsRule}"
          "-${ip} -6 rule del ${tsRule}"
          "${ip} -6 rule add ${tsRule}"
        ];
        ExecStop = [
          "${nft} delete table inet mullvad-exclude-tailscale"
          "-${ip} rule del ${tsRule}"
          "-${ip} -6 rule del ${tsRule}"
        ];
      };
    };

  environment.systemPackages = [
    pkgs.firefox
    pkgs.flameshot
    pkgs.gparted
    pkgs.wl-clipboard
  ];

  system.stateVersion = "26.05";
}
