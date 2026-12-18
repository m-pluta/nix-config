{
  config,
  inputs,
  lib,
  ...
}:
let
  # Packages for this user on this host only
  hostHome = ./hosts + "/${config.networking.hostName}.nix";
in
{
  nix.settings.trusted-users = [ "mikey" ];

  home-manager.users.mikey.imports = [
    inputs.agenix.homeManagerModules.default
    inputs.nix-index-database.homeModules.nix-index
    ./home.nix
    ./age.nix
    inputs.rex.homeModules.default
    ./rex.nix
  ]
  ++ lib.optional (builtins.pathExists hostHome) hostHome;

  users = {
    mutableUsers = false;
    users = {
      mikey = {
        uid = 1000;
        isNormalUser = true;
        # Keeps the Rex user server running without an open login
        linger = true;
        description = "Michal Pluta";
        hashedPasswordFile = config.age.secrets.user-password-mikey.path;
        extraGroups = [
          "wheel"
          "users"
        ];
        group = "mikey";
        openssh.authorizedKeys.keys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINe+skoB2pgfMgyvHY0XRc/ki+8X7eTxzWzPH/DDrTaj mikey@mikebook-ubuntu"
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHCcBOLxpnZq29yWhzfk5rrrWLPOhd2PnhoUukBNcUUX mikey@mikephone"
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIESUXcwoQXvCJWybfpe8oTZLTHrB0I4L9JJ4g13nIN3w mikey@mikebook-nix"
        ];
      };
    };
    groups = {
      mikey = {
        gid = 1000;
      };
    };
  };

  age.secrets.user-password-mikey.file = "${inputs.secrets}/users/mikey.age";
}
