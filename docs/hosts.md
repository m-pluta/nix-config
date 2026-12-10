# Hosts

Each folder in `modules/machines/nixos/` that contains a `configuration.nix` is a host. The folder name is the host name and the name of its `nixosConfigurations` output. `_common` is not a host: all hosts import it.

## Files of a host

| File | Required | Contents |
|---|---|---|
| `configuration.nix` | Yes | The settings of the host, and its `homelab` settings. |
| `hardware-configuration.nix` | No | The hardware settings from `nixos-generate-config`. All current hosts have one, and `configuration.nix` imports it. |
| `meta.nix` | Yes | How the host is deployed. See [meta.nix](#metanix). |
| Other `.nix` files | No | A long topic in a separate file, for example `disko.nix`. `configuration.nix` imports them. |

## Modules of all hosts

All hosts get these modules:

- `_common`
- `modules/homelab` and `modules/misc/wifi`
- the users `mikey` and `root`
- the agenix, autoaspm, disko, disko-zfs and home-manager modules

The `deployment` value in `meta.nix` adds one more module:

- `push` hosts get the `deploy` user.
- `pull` hosts get comin.

## meta.nix

```nix
{
  deployment = "push";
}
```

| `deployment` | How the host is deployed |
|---|---|
| `push` | CI deploys the host after each merge to `main`. The host is in the `deploy.nodes` output and has the `deploy` user. |
| `pull` | comin on the host gets `main` and deploys it. |
| `manual` | Nothing deploys the host. Use the `just` recipes. |

Evaluation fails when `deployment` has a different value. See [deployment.md](deployment.md) for each method.
