{
  config,
  pkgs,
  lib,
  ...
}:
let
  lan = config.homelab.networks.${config.networking.hostName}.lan;
in
{
  imports = [
    ./age-secrets.nix
    ./filesystems
    ./networks.nix
    ./nix
  ];

  i18n.defaultLocale = lib.mkDefault "en_GB.UTF-8";
  console.keyMap = lib.mkDefault "uk";
  time.timeZone = lib.mkDefault "Europe/London";

  boot = {
    loader.systemd-boot.enable = lib.mkDefault true;
    loader.systemd-boot.configurationLimit = lib.mkDefault 10;
    loader.efi.canTouchEfiVariables = lib.mkDefault true;
    loader.timeout = lib.mkDefault 5;
    tmp.cleanOnBoot = lib.mkDefault true;
  };

  networking.nameservers = lib.mkDefault [
    "1.1.1.1"
    "8.8.8.8"
  ];
  networking.networkmanager.enable = lib.mkDefault false;
  networking.firewall.enable = lib.mkDefault true;

  services.ntp.enable = lib.mkDefault true;

  services.openssh = {
    enable = lib.mkDefault true;
    openFirewall = false;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
      KexAlgorithms = [
        "mlkem768x25519-sha256"
        "sntrup761x25519-sha512"
        "sntrup761x25519-sha512@openssh.com"
        "curve25519-sha256"
        "curve25519-sha256@libssh.org"
        "diffie-hellman-group-exchange-sha256"
        # RexPocket uses JSch, which has no curve25519
        "diffie-hellman-group16-sha512"
      ];
      ClientAliveInterval = lib.mkDefault 60;
      ClientAliveCountMax = lib.mkDefault 5;
    };
    ports = [ 22 ];
  };

  # SSH is open on the LAN and the tailnet.
  networking.firewall.interfaces = lib.mkMerge [
    { tailscale0.allowedTCPPorts = [ 22 ]; }
    (lib.mkIf (lan != null) {
      ${lan.interface}.allowedTCPPorts = [ 22 ];
    })
  ];

  security = {
    doas.enable = lib.mkDefault false;
    sudo = {
      enable = lib.mkDefault true;
      wheelNeedsPassword = lib.mkDefault false;
    };
  };

  programs.git.enable = lib.mkDefault true;
  programs.mosh = {
    enable = lib.mkDefault true;
    openFirewall = false;
  };
  programs.htop.enable = lib.mkDefault true;

  # services.autoaspm.enable = lib.mkDefault true;
  # powerManagement.powertop.enable = lib.mkDefault true;

  homelab = {
    motd.enable = lib.mkDefault true;
    tailscale.enable = lib.mkDefault true;
    services.ntfy.failedUnitAlerts.enable = lib.mkDefault true;
  };

  age = {
    identityPaths = [
      "/etc/ssh/ssh_host_ed25519_key"
    ];
  };

  environment.systemPackages = with pkgs; [
    # Shell essentials
    jq
    neovim
    ripgrep
    unzip
    tmux
    tree

    # Networking
    curl
    wget
    iperf3
    nmap
    rsync
    ookla-speedtest

    # System monitoring
    btop
    fastfetch
    iotop
    lm_sensors
    ncdu

    # Hardware diagnostics
    pciutils
    usbutils
    smartmontools
    stress-ng
    parted
  ];
}
