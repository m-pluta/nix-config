{
  config,
  inputs,
  pkgs,
  ...
}:
let
  unstable = import inputs.nixpkgs-unstable {
    inherit (pkgs.stdenv.hostPlatform) system;
    config.allowUnfree = true;
  };
in
{
  imports = [ ./helix.nix ];

  home.packages = with pkgs; [
    atool
    audacity
    discord
    flameshot
    gimp
    google-chrome
    mpv
    mullvad-vpn
    fastfetch
    neovim
    obs-studio
    popcorntime
    qbittorrent
    shotcut
    spotify
    vlc
    zotero
  ];

  fonts.fontconfig.enable = true;

  programs = {
    direnv = {
      enable = true;
      nix-direnv.enable = true;
    };

    atuin = {
      enable = true;
      enableZshIntegration = true;
      settings = {
        auto_sync = false;
        update_check = false;
        dialect = "uk";
        invert = true;
        smart_sort = true;
        style = "compact";
        keymap_mode = "vim-insert";
        enter_accept = true;
        filter_mode_shell_up_key_binding = "session";
        workspaces = true;
        daemon.enabled = true;
      };
    };

    alacritty.enable = true;
    kitty = {
      enable = true;
      themeFile = "Dark_Pastel";
      settings = {
        shell = "bash";
        editor = "hx";
        background_opacity = "1";
        dynamic_background_opacity = "yes";
      };
      environment = {
        EDITOR = "hx";
        VISUAL = "hx";
      };
    };

    vscode = {
      enable = true;
      # The stable package does not build.
      package = unstable.vscode.fhs;
    };

    fzf = {
      enable = true;
      enableZshIntegration = true;
    };
  };

  xdg = {
    enable = true;
    mime.enable = true;
    mimeApps.enable = true;
    userDirs = {
      setSessionVariables = true;
      enable = true;
      documents = "${config.home.homeDirectory}/Documents";
      download = "${config.home.homeDirectory}/Downloads";
    };
  };

  systemd.user = {
    enable = true;
    services.atuin-daemon = {
      Unit.Description = "Run the atuin daemon.";
      Install.WantedBy = [ "default.target" ];
      Service.ExecStart = "${pkgs.atuin}/bin/atuin daemon";
    };
  };
}
