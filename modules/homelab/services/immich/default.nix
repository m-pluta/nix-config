{
  config,
  lib,
  inputs,
  ...
}:
let
  service = "immich";
  serviceLib = import ../lib.nix { inherit lib; };
  hl = config.homelab;
  cfg = hl.services.${service};
in
{
  options.homelab.services.${service} =
    serviceLib.mkServiceOptions {
      port = 2283;
      url = "photos.${hl.mainDomain}";
      shortcut = "photos";
      monitoredServices = [
        "immich-server.service"
        "immich-machine-learning.service"
      ];
      auth.oidc = {
        enable = true;
        redirectPaths = [
          "/auth/login"
          "/user-settings"
          "/api/oauth/mobile-redirect"
        ];
      };
      homepage = {
        name = "Immich";
        description = "Self-hosted photo and video management solution";
        icon = "immich.svg";
        category = "Media";
      };
    }
    // {
      mediaDir = lib.mkOption {
        type = lib.types.path;
      };
    };
  config = lib.mkIf cfg.enable {
    # openexr 3.5.4 in NixOS 26.11 asks for newer build and scikit-build-core
    # than nixpkgs has, so immich-machine-learning does not build.
    # Remove when nixpkgs builds openexr again.
    nixpkgs.overlays = [
      (_: prev: {
        pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
          (_: pyPrev: {
            openexr = pyPrev.openexr.overridePythonAttrs (old: {
              pypaBuildFlags = (old.pypaBuildFlags or [ ]) ++ [ "--skip-dependency-check" ];
            });
          })
        ];
      })
    ];

    users.users.${service}.extraGroups = [
      "media"
      "video"
      "render"
    ];
    services.${service} = {
      enable = true;
      host = "127.0.0.1";
      port = cfg.port;
      mediaLocation = "${cfg.mediaDir}";
      # Immich's whole config, including settings once changed in the admin UI
      settings = {
        storageTemplate.enabled = true;
        passwordLogin.enabled = false;
        server.externalDomain = "https://${cfg.url}";
        oauth = {
          enabled = true;
          buttonText = "Log in with Kanidm";
          issuerUrl = "https://${hl.services.kanidm.url}/oauth2/openid/${service}";
          clientId = service;
          clientSecret._secret = config.age.secrets."${service}-kanidm-secret".path;
          scope = "openid email profile";
          signingAlgorithm = "ES256";
          autoRegister = true;
          # Mobile app logins return through this page
          mobileOverrideEnabled = true;
          mobileRedirectUri = "https://${cfg.url}/api/oauth/mobile-redirect";
        };
      };
    };
    age.secrets."${service}-kanidm-secret".file =
      "${inputs.secrets}/services/kanidm/clients/${service}.age";
    systemd.tmpfiles.rules = [ "d /var/lib/${service} 0700 ${service} ${service} - -" ];
    homelab.ingress.routes."${cfg.url}" = {
      port = cfg.port;
      shortcut = cfg.shortcut;
    };
  };

}
