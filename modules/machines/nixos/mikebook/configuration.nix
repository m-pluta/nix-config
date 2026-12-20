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

  # The function row sends the special functions without Fn
  services.keyd =
    let
      blockRecording = "/sys/class/firmware-attributes/samsung-galaxybook/attributes/block_recording/current_value";
      # Switch the camera and microphone block on or off
      toggleCamera = pkgs.writeShellScript "toggle-camera" ''
        if [ "$(cat ${blockRecording})" = 1 ]; then
          echo 0 > ${blockRecording}
        else
          echo 1 > ${blockRecording}
        fi
      '';
      # Send the keyboard backlight keys of GNOME, so GNOME shows its popup.
      # Go up one level, then back to off after the highest level.
      cycleBacklight = pkgs.writeShellScript "cycle-kbd-backlight" ''
        kbd() {
          ${pkgs.systemd}/bin/busctl --system call org.freedesktop.UPower \
            /org/freedesktop/UPower/KbdBacklight \
            org.freedesktop.UPower.KbdBacklight "$@"
        }
        max=$(kbd GetMaxBrightness | cut -d' ' -f2)
        now=$(kbd GetBrightness | cut -d' ' -f2)
        if [ "$now" -ge "$max" ]; then
          for _ in $(seq "$max"); do
            ${pkgs.keyd}/bin/keyd do kbdillumdown
          done
        else
          ${pkgs.keyd}/bin/keyd do kbdillumup
        fi
      '';
      # Turn the touchpad on or off in the desktop settings of mikey
      toggleTouchpad = pkgs.writeShellScript "toggle-touchpad" ''
        gsettings() {
          ${pkgs.util-linux}/bin/runuser -u mikey -- env \
            DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$(id -u mikey)/bus \
            ${pkgs.glib}/bin/gsettings "$@"
        }
        schema=org.gnome.desktop.peripherals.touchpad
        if [ "$(gsettings get $schema send-events)" = "'disabled'" ]; then
          gsettings set $schema send-events enabled
        else
          gsettings set $schema send-events disabled
        fi
      '';
      # Go to the next power profile
      cycleProfile = pkgs.writeShellScript "cycle-power-profile" ''
        case "$(${pkgs.power-profiles-daemon}/bin/powerprofilesctl get)" in
          power-saver) next=balanced ;;
          balanced) next=performance ;;
          *) next=power-saver ;;
        esac
        ${pkgs.power-profiles-daemon}/bin/powerprofilesctl set "$next"
      '';
    in
    {
      enable = true;
      keyboards.internal = {
        ids = [ "0001:0001" ];
        settings.main = {
          f1 = "config";
          f2 = "brightnessdown";
          f3 = "brightnessup";
          f5 = "command(${toggleTouchpad})";
          f6 = "mute";
          f7 = "volumedown";
          f8 = "volumeup";
          f9 = "command(${cycleBacklight})";
          f10 = "command(${toggleCamera})";
          f11 = "command(${cycleProfile})";
          # Alt+Escape locks the screen
          f12 = "A-esc";
        };
      };
    };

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
