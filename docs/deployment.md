# Deployment

The `deployment` value in the `meta.nix` of a host sets how the host is deployed. See [hosts.md](hosts.md#metanix).

## Push hosts

After each push to `main`, the `deploy` workflow deploys each push host with deploy-rs. It connects over SSH as the `deploy` user. See [ci.md](ci.md#deployyml).

When the merged pull request has the `NO DEPLOY` label, the workflow does not deploy.

To deploy a push host from your machine:

```sh
just deploy <host>
```

## Pull hosts

comin runs on each pull host. It gets the `main` branch of nix-config from Forgejo over SSH, with the SSH host key of the host.

comin fetches `main`:

- when a message with the `push` tag arrives on the ntfy topic `nix-config`. A Forgejo webhook sends this message for each push to `main`.
- every 15 minutes, if a message did not arrive.

For each new commit, comin evaluates the host, builds it and switches to it. The build usually comes from the binary cache, because CI built the host in the pull request. When the system does not change, comin does not switch.

The `NO DEPLOY` label does not apply to pull hosts.

## All hosts

These recipes evaluate and build on mikelab, and activate on the host. Set `BUILD_HOST=` to evaluate and build on your machine.

| Recipe | Action |
|---|---|
| `just dry-activate <host>` | Show what changes, but do not activate. |
| `just test <host>` | Activate until the next reboot. |
| `just boot <host>` | Activate at the next reboot. |
| `just switch <host>` | Activate now and at each boot. |

After `just boot`, or when a deployment needs a new kernel, reboot the host:

```sh
just reboot <host>
```

A manual host is deployed only with these recipes.
