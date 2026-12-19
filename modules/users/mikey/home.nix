{ pkgs, inputs, ... }:
{
  home = {
    username = "mikey";
    homeDirectory = "/home/mikey";
    stateVersion = "25.11";
    # Packages for this user on all hosts
    packages = [
      pkgs.age
      pkgs.bat
      pkgs.chezmoi
      pkgs.claude-code
      pkgs.codex
      pkgs.difftastic
      pkgs.direnv
      pkgs.eza
      pkgs.fd
      pkgs.forgejo-cli
      pkgs.fzf
      pkgs.gh
      inputs.helix.packages.${pkgs.stdenv.hostPlatform.system}.helix
      pkgs.jujutsu
      pkgs.nix-direnv
      pkgs.pi-coding-agent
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
