# CI

The workflows are in `.forgejo/workflows/`.

## checks.yml

Makes sure that a pull request is safe to merge. It checks the flake, builds each host and makes sure that the README is current. For a pull request, it also shows in a comment how each host changes. The binary cache keeps the builds, thus the deployment after the merge does not build again.

## deploy.yml

Deploys the push hosts after each merge to `main`, unless the merged pull request has the `NO DEPLOY` label. See [deployment.md](deployment.md).

## Work in progress

To stop a pull request from merging, start its title with `WIP:`. Forgejo does not merge it until the prefix is removed.

## update-flake-lock.yml

Keeps the flake inputs current. Each week, it opens a pull request that updates `flake.lock`.
