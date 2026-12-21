<h1 align="center">Aaron's NixOS Config</h1>

<p align="center">
  <img src="https://raw.githubusercontent.com/27Aaron/27Aaron/main/assets/dividers/laser.svg" width="520" alt="" />
</p>

<p align="center">
  <a href="https://nixos.org/">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://img.shields.io/badge/NixOS-27.05-EE827C?style=for-the-badge&logo=nixos&logoColor=C2A2E8&labelColor=1B1B1D" />
      <source media="(prefers-color-scheme: light)" srcset="https://img.shields.io/badge/NixOS-27.05-CE514F?style=for-the-badge&logo=nixos&logoColor=7D5EA0&labelColor=F7F2EE" />
      <img alt="NixOS 27.05" src="https://img.shields.io/badge/NixOS-27.05-EE827C?style=for-the-badge&logo=nixos&logoColor=C2A2E8&labelColor=1B1B1D" />
    </picture>
  </a>
  <a href="https://github.com/nix-community/home-manager">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://img.shields.io/badge/Home%20Manager-declarative-EE827C?style=for-the-badge&logo=nixos&logoColor=C2A2E8&labelColor=1B1B1D" />
      <source media="(prefers-color-scheme: light)" srcset="https://img.shields.io/badge/Home%20Manager-declarative-CE514F?style=for-the-badge&logo=nixos&logoColor=7D5EA0&labelColor=F7F2EE" />
      <img alt="Home Manager" src="https://img.shields.io/badge/Home%20Manager-declarative-EE827C?style=for-the-badge&logo=nixos&logoColor=C2A2E8&labelColor=1B1B1D" />
    </picture>
  </a>
  <a href="https://github.com/nix-community/preservation">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://img.shields.io/badge/Root-tmpfs-EE827C?style=for-the-badge&logo=linux&logoColor=F2C478&labelColor=1B1B1D" />
      <source media="(prefers-color-scheme: light)" srcset="https://img.shields.io/badge/Root-tmpfs-CE514F?style=for-the-badge&logo=linux&logoColor=B8781C&labelColor=F7F2EE" />
      <img alt="Ephemeral tmpfs root" src="https://img.shields.io/badge/Root-tmpfs-EE827C?style=for-the-badge&logo=linux&logoColor=F2C478&labelColor=1B1B1D" />
    </picture>
  </a>
  <a href="https://github.com/Mic92/sops-nix">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://img.shields.io/badge/Secrets-sops--nix-EE827C?style=for-the-badge&logo=gnuprivacyguard&logoColor=8BC799&labelColor=1B1B1D" />
      <source media="(prefers-color-scheme: light)" srcset="https://img.shields.io/badge/Secrets-sops--nix-CE514F?style=for-the-badge&logo=gnuprivacyguard&logoColor=3D8051&labelColor=F7F2EE" />
      <img alt="Secrets managed with sops-nix" src="https://img.shields.io/badge/Secrets-sops--nix-EE827C?style=for-the-badge&logo=gnuprivacyguard&logoColor=8BC799&labelColor=1B1B1D" />
    </picture>
  </a>
</p>

## Overview

A Nix flake for Proxmox VE virtual machines and bare-metal hosts.

- **Ephemeral root:** `/` is a `tmpfs` wiped on every boot; persistent state is declared per module via [preservation](https://github.com/nix-community/preservation) on Btrfs subvolumes (`0700` by default for private state).
- **Composable modules:** everything outside `core/` is opt-in and auto-discovered, with Home Manager config co-located via `hm'` so host files stay limited to feature toggles.
- **Isolated secrets:** encrypted with `sops-nix` in a private `nix-secrets` input and decrypted via host ed25519 SSH keys.
- **Eval security gate:** `just check` verifies firewall ports, trusted caches, kernel sysctls, and persistence permissions across every host before building.

## Hosts

| Host | Machine | Role |
|---|---|---|
| [Argus](hosts/argus/) | Proxmox VM | LAN DNS filter (`AdGuard Home`, `mosdns`) |
| [Charon](hosts/charon/) | Proxmox VM | LAN gateway and proxy (`mihomo` TUN, IPv6) |
| [Hydra](hosts/hydra/) | Proxmox VM | AI gateway (`magpie`, `mihomo-lite`) |
| [Hermes](hosts/hermes/) | MECHREVO WUJIE14XA (Ryzen 7 8845HS) | Laptop (`Niri`, `Noctalia`, LUKS + TPM2, `lanzaboote`) |
| [Selene](hosts/selene/) | Beelink SER6 Pro VEST (Ryzen 7 7735HS) | Headless dev server (Rust ramdisk, `code-server`, `magpie`, LUKS + TPM2, `lanzaboote`) |

## Layout

| Path | Contents |
|---|---|
| [`hosts/`](hosts/README.md) | Auto-discovered host directories (`nixosConfigurations.<name>`) |
| [`modules/`](modules/README.md) | Domain-grouped NixOS modules with inline Home Manager config |
| [`tests/`](tests/README.md) | Host-wide security eval assertions |
| [`vars/`](vars/) | Shared non-secret values (username, SSH public keys) |
| [`lib/`](lib/) | Module auto-collector and shared service helpers |

## Security

[SECURITY.md](SECURITY.md) covers security controls, eval tests, trusted inputs, secret handling, Secure Boot, and update procedures. [WORKAROUNDS.md](WORKAROUNDS.md) tracks temporary pins and accepted exceptions with removal conditions.

## References

- [Misterio77/Foundry](https://github.com/Misterio77/Foundry)
- [ryan4yin/nix-config](https://github.com/ryan4yin/nix-config)
- [xddxdd/nixos-config](https://github.com/xddxdd/nixos-config)
