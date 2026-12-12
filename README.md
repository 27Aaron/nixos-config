<h2 align="center">❄️ Aaron's Nix Config ❄️</h2>

<p align="center">
  <img src="https://raw.githubusercontent.com/catppuccin/catppuccin/main/assets/palette/macchiato.png" width="400" alt="Catppuccin Macchiato color palette" />
</p>

<p align="center">
  <a href="https://nixos.org/">
      <img src="https://img.shields.io/badge/NixOS-26.11-informational.svg?style=for-the-badge&logo=nixos&color=F2CDCD&logoColor=D9E0EE&labelColor=302D41"></a>
  <a href="https://github.com/nix-community/home-manager">
    <img alt="Home Manager" src="https://img.shields.io/badge/Home%20Manager-declarative-7EBAE4?style=for-the-badge&logo=nixos&color=F2CDCD&logoColor=D9E0EE&labelColor=302D41" />
  </a>
</p>

## Overview

A flake for NixOS hosts.

- **Ephemeral root:** `/` is a tmpfs wiped on every boot; only state registered with [preservation](https://github.com/nix-community/preservation) survives.
- **Storage:** LUKS2 with FIDO2 or TPM2 unlock, Btrfs subvolumes, btrbk snapshots of the persistent volume, and an encrypted swapfile for hibernation.
- **Desktop:** niri with the Noctalia shell, greetd, PipeWire, and Fcitx5 with Rime.
- **Gaming:** Steam with GE-Proton and DW-Proton, plus GameMode and MangoHud; the game library lives on a Btrfs subvolume that snapshots skip.
- **Secrets:** sops-nix, with the encrypted files kept in a separate private repository.
- **Modules:** collected automatically; apart from the always-on core, each stays off until a host enables it, so a host file is mostly switches.

## Hosts

| Host | Machine | Role |
|---|---|---|
| `hermes` | MECHREVO WUJIE 14XA, Ryzen 7 8845HS | laptop, niri desktop |
| `janus` | Proxmox VM, 4 vCPU, 1 GB | headless server, LAN proxy with mihomo |
| `selene` | Beelink SER6 Pro VEST, Ryzen 7 7735HS | niri desktop, also reached over SSH |
| `hydra` | Proxmox VM, home lab | headless AI gateway with magpie and mihomo |
| `iris` | Proxmox VM | headless LAN DNS server with AdGuard Home and mosdns |

## Layout

| Path | Contents |
|---|---|
| [`hosts/`](hosts/README.md) | one directory per machine; each becomes a `nixosConfigurations` entry |
| [`modules/`](modules/README.md) | NixOS modules grouped by purpose; user-level settings live beside the system ones |
| [`vars/`](vars/) | shared non-secret values such as the user name and SSH public keys |
| [`tests/`](tests/README.md) | eval tests for security settings, run by `just check` |
| [`scripts/`](scripts/) | small checks run by `just check` |
| [`.githooks/`](.githooks/) | Git hooks installed by `just hooks` |
| [`lib/`](lib/) | the module collector and the shared nixpak sandbox module |

## Security

[SECURITY.md](SECURITY.md) lists each security control and the test that checks it, the trusted flake inputs, and how secrets and updates are handled. [WORKAROUNDS.md](WORKAROUNDS.md) tracks temporary workarounds, pins, and accepted security exceptions, each with the condition for removing it.

## References

- [Misterio77/Foundry](https://github.com/Misterio77/Foundry)
- [ryan4yin/nix-config](https://github.com/ryan4yin/nix-config)
- [xddxdd/nixos-config](https://github.com/xddxdd/nixos-config)
