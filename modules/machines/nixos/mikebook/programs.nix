{ pkgs, ... }:
{
  services = {
    logrotate.enable = true;
    fail2ban.enable = true;
    mullvad-vpn.enable = true;
  };

  programs = {
    neovim.defaultEditor = false;
    firefox.enable = true;
    steam.enable = true;
    gnupg.agent = {
      enable = true;
      enableSSHSupport = true;
    };
    starship.enable = true;
    nh = {
      enable = true;
      clean = {
        enable = true;
        extraArgs = "--keep-since 1M --keep 10 --nogcroots";
      };
    };
  };

  environment = {
    variables = {
      EDITOR = "hx";
      VISUAL = "hx";
    };
    systemPackages = with pkgs; [
      vim
      fd
      ripgrep
      git
      unzip
      wget
      gparted
      tree
      btop
      htop
      haruna
      hardinfo2
    ];
  };
}
