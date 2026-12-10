# Packages

A package goes in one of four places. Find the place from two questions: which hosts need the package, and is it for the system or only for one user?

|  | System | One user (home-manager) |
|---|---|---|
| All hosts | `modules/machines/nixos/_common/default.nix` | `modules/users/<user>/home.nix` |
| One host | `modules/machines/nixos/<host>/configuration.nix` | `modules/users/<user>/hosts/<host>.nix` |

## System or user

A system package is a package that the machine needs: tools for root and for repairs, the desktop session, and the tools of a service on the host.

A package that only one user uses goes in the home-manager configuration of that user.

## Host files of a user

The module of a user imports `modules/users/<user>/hosts/<host>.nix` when the file exists. Make the file to add packages for the user on one host only.

## Packages only

Nix installs the packages. The configuration of the tools, for example the shell, the prompt, the editor and git, comes from chezmoi, not from Nix.
