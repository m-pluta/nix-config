{ pkgs, ... }:
{
  nixpkgs = {
    overlays = [ ];
    config = {
      allowUnfree = true;
      allowUnfreePredicate = (_: true);
    };
  };

  home = {
    username = "mikey";
    homeDirectory = "/home/mikey";
    stateVersion = "25.11";
    # Packages for this user on all hosts
    packages = [
      pkgs.age
      pkgs.bat
      pkgs.chezmoi
      pkgs.difftastic
      pkgs.direnv
      pkgs.eza
      pkgs.fd
      pkgs.forgejo-cli
      pkgs.fzf
      pkgs.gh
      pkgs.helix
      pkgs.jujutsu
      pkgs.nix-direnv
      pkgs.poop
      pkgs.starship
      pkgs.tokei
      pkgs.zellij
    ];
  };

  programs.nix-index.enable = true;
  programs.home-manager.enable = true;
  systemd.user.startServices = "sd-switch";
}
