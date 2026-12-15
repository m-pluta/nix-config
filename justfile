# Evaluate and build on mikelab by default; BUILD_HOST= does both locally
build_host := env("BUILD_HOST", "mikelab")

identity := home_directory() / ".ssh/id_ed25519"
age_identity := env("AGE_IDENTITY", identity)

update input="":
  nix flake update {{ input }}

check:
  nix flake check

# Regenerate the service list into `out` (default: README.md, edit in place)
readme out="README.md":
  (grep -B 99999 "BEGIN SERVICE LIST" README.md && nix eval --offline --raw --file bin/generateServicesTable.nix && grep -A 99999 "END SERVICE LIST" README.md) > {{out}}.tmp
  mv {{out}}.tmp {{out}}

# Print the hosts of a checkout with their deployment, as JSON
hosts dir=".":
  nix-instantiate --eval --strict --json bin/hosts.nix --argstr dir "$(realpath {{dir}})"

dry-activate host: (rebuild "dry-activate" host)

test host: (rebuild "test" host)

boot host: (rebuild "boot" host)

switch host: (rebuild "switch" host)

# Copies the flake and its inputs to the build host, which evaluates and
# builds. Other hosts activate from the build host. The local host copies the
# system back and activates here with sudo.
[private]
rebuild action host:
  #!/usr/bin/env bash
  set -euo pipefail
  local_host=$([ "{{host}}" = "$(uname -n)" ] && echo true || echo false)
  if [ -z "{{build_host}}" ]; then
    if $local_host; then
      exec nixos-rebuild {{action}} --flake .#{{host}} --sudo
    fi
    exec nixos-rebuild {{action}} --flake .#{{host}} --target-host {{host}} --sudo
  fi
  src=$(nix flake archive --to ssh-ng://{{build_host}} --json | jq -r .path)
  if $local_host; then
    out=$(ssh -A {{build_host}} nix build --no-link --print-out-paths --option accept-flake-config true "$src#nixosConfigurations.{{host}}.config.system.build.toplevel")
    nix copy --from ssh-ng://{{build_host}} --no-check-sigs --substitute-on-destination "$out"
    exec nixos-rebuild {{action}} --store-path "$out" --sudo
  fi
  target="{{ if host == build_host { "" } else { "--target-host " + host } }}"
  ssh -A {{build_host}} nixos-rebuild {{action}} --flake "$src#{{host}}" $target --sudo --option accept-flake-config true

deploy host:
  deploy .#{{host}}

# Print a one-time link for a person to set up their Kanidm login: just invite mikey
invite name:
  ssh -t mikeway sudo kanidm-invite {{name}}

reboot host:
  ssh {{host}} sudo reboot

shutdown host:
  ssh {{host}} sudo shutdown now

# Run a throwaway local Grafana for editing dashboards, with metrics from vm.mpluta.dev
grafana-dev:
  #!/usr/bin/env bash
  set -euo pipefail
  grafana=$(nix build --no-link --print-out-paths --inputs-from . nixpkgs#grafana)
  state=$(mktemp -d)
  trap 'rm -rf "$state"' EXIT
  mkdir -p "$state/plugins" "$state"/provisioning/{alerting,dashboards,datasources,plugins}
  cat >"$state/provisioning/datasources/dev.yaml" <<YAML
  apiVersion: 1
  datasources:
    - name: VictoriaMetrics
      type: prometheus
      url: https://vm.mpluta.dev
      isDefault: true
  YAML
  cat >"$state/provisioning/dashboards/dev.yaml" <<YAML
  apiVersion: 1
  providers:
    - name: nix-config
      updateIntervalSeconds: 3
      allowUiUpdates: true
      options:
        path: $PWD/modules/homelab/services/monitoring/grafana/dashboards
  YAML
  echo "Grafana: http://127.0.0.1:13000/d/storage"
  GF_PATHS_DATA="$state/data" \
    GF_PATHS_LOGS="$state/logs" \
    GF_PATHS_PLUGINS="$state/plugins" \
    GF_PATHS_PROVISIONING="$state/provisioning" \
    GF_SERVER_HTTP_ADDR=127.0.0.1 \
    GF_SERVER_HTTP_PORT=13000 \
    GF_AUTH_ANONYMOUS_ENABLED=true \
    GF_AUTH_ANONYMOUS_ORG_ROLE=Admin \
    GF_LOG_LEVEL=warn \
    "$grafana/bin/grafana" server --homepath "$grafana/share/grafana"

# Run OpenTofu on infra/, e.g. `just infra plan`
infra *args="plan":
  #!/usr/bin/env bash
  set -euo pipefail
  secrets=$(nix eval --raw --impure --expr '(builtins.getFlake (toString ./.)).inputs.secrets.outPath')
  decrypt() { age -d -i "{{age_identity}}" "$secrets/$1"; }
  CLOUDFLARE_API_TOKEN=$(decrypt admin/tofu/cloudflare-token.age)
  export CLOUDFLARE_API_TOKEN
  TAILSCALE_OAUTH_CLIENT_ID=$(decrypt admin/tofu/tailscale-oauth-id.age)
  TAILSCALE_OAUTH_CLIENT_SECRET=$(decrypt admin/tofu/tailscale-oauth-secret.age)
  export TAILSCALE_OAUTH_CLIENT_ID TAILSCALE_OAUTH_CLIENT_SECRET
  for file in "$secrets"/network/cloudflare/tunnels/*.age; do
    export "TF_VAR_tunnel_secret_$(basename "$file" .age)=$(decrypt "network/cloudflare/tunnels/$(basename "$file")")"
  done
  passphrase=$(decrypt admin/tofu/state-passphrase.age)
  export TF_ENCRYPTION="
    key_provider \"pbkdf2\" \"state\" {
      passphrase = \"$passphrase\"
    }
    method \"aes_gcm\" \"state\" {
      keys = key_provider.pbkdf2.state
    }
    state {
      method   = method.aes_gcm.state
      enforced = true
    }
    plan {
      method   = method.aes_gcm.state
      enforced = true
    }
  "
  cd infra
  install -m 644 "$(nix build --no-link --print-out-paths ..#infra)" config.tf.json
  tofu init -input=false >/dev/null
  tofu {{args}}
