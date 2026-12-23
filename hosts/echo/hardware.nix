{ inputs, pkgs, ... }:
{
  imports = [
    inputs.nixos-phicomm-n1.nixosModules.default
  ];

  boot.kernelPackages = pkgs.linuxPackages_latest;

  hardware.phicommN1 = {
    bluetooth.enable = true;
    headless.enable = true;
  };

  nix.optimise.automatic = false;

  programs.nh.clean.extraArgs = "--keep 3 --keep-since 7d --keep-one";

  # 配合 8 GB eMMC 與 2 GB 記憶體縮小日誌與 core dump 上限。
  core'.logging = {
    journalMaxUse = "32M";
    journalRuntimeMaxUse = "32M";
    coredumpMaxUse = "64M";
  };
}
