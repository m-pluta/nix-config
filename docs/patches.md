# Patches

A patch changes software that comes from upstream, when upstream does not have the change. Keep the patches in this repository.

## Where the patches are

Each patched program has a `patches` directory next to its module.

The module reads all `.patch` files from the directory, in the order of their names. To add a patch, add a file.

## File names

Name each file `NNNN-name.patch`, where `NNNN` is the position number with four digits. Put the patches that other patches do not need first, because they are the least likely to conflict when the upstream source changes.

## File content

Each patch starts with the commit message, in the format of `git format-patch`. Write the patch in a clone of the upstream source, with one commit for each patch, and make the files with `git format-patch`.

## Apply the patches

Use `applyPatches` on the source, or `patches` in `overrideAttrs` of the package. Use the second way when the patches only change the package. Use the first way when a patch also changes a Nix file that the configuration imports. In that case, build the package and import the module from the patched source.

The first way imports a file from a derivation. Because `pkgs` is not available while the imports resolve, take `applyPatches` from the `nixpkgs` input.

## Update upstream

When the input or the package version changes, check that each patch still applies. Remove a patch when upstream has the change.
