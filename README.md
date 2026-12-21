<h2 align="center">❄️ Aaron's Nix Config ❄️</h2>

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
</p>

## Overview

A Nix flake for NixOS Proxmox VE virtual machines and bare-metal hosts.

- **Ephemeral root:** `/` is a tmpfs wiped on every boot; only state registered with [preservation](https://github.com/nix-community/preservation) survives on Btrfs subvolumes.
- **Secrets:** sops-nix with encrypted files in a separate private repository.
- **Modules:** auto-discovered; everything outside `core/` is opt-in, so host files stay limited to feature toggles.

## Hosts

| Host | Machine | Role |
|---|---|---|
| Argus | Proxmox VM | LAN DNS filter (AdGuard Home, mosdns) |
| Charon | Proxmox VM | LAN gateway and proxy (mihomo) |
| Hydra | Proxmox VM | AI gateway (magpie, mihomo-lite) |
| Hermes | MECHREVO WUJIE14XA | Laptop (Ryzen 7 8845HS, LUKS + TPM2, lanzaboote) |
| Selene | Beelink SER6 Pro VEST | Headless dev server (Ryzen 7 7735HS, 64 GB, LUKS + TPM2, lanzaboote) |

## Layout

| Path | Contents |
|---|---|
| [`hosts/`](hosts/README.md) | per-host directories; each maps to a `nixosConfigurations` entry |
| [`modules/`](modules/README.md) | NixOS modules grouped by domain; Home Manager config lives inline |
| [`vars/`](vars/) | shared non-secret values (username, SSH public keys) |
| [`tests/`](tests/README.md) | security eval tests run by `just check` |
| [`lib/`](lib/) | module collector and shared service helpers |

## Security

[SECURITY.md](SECURITY.md) documents security controls, eval tests, trusted flake inputs, secret handling, and update procedures. [WORKAROUNDS.md](WORKAROUNDS.md) tracks temporary workarounds, version pins, and accepted security exceptions with their removal conditions.

## References

- [Misterio77/Foundry](https://github.com/Misterio77/Foundry)
- [ryan4yin/nix-config](https://github.com/ryan4yin/nix-config)
- [xddxdd/nixos-config](https://github.com/xddxdd/nixos-config)
