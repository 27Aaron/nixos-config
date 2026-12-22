{ inputs, pkgs, ... }:
{
  imports = [
    inputs.nixos-phicomm-n1.nixosModules.default
  ];

  boot.kernelPackages = pkgs.linuxPackages_latest;

  # core/nix.nix 以 programs.nh.clean 執行垃圾回收,停用上游 nix.gc 避免衝突。
  nix.gc.automatic = false;

  programs.nh.clean.extraArgs = "--keep 3 --keep-since 7d --keep-one";

  # 配合 8 GB eMMC 與 2 GB 記憶體縮小日誌與 core dump 上限。
  core'.logging = {
    journalMaxUse = "64M";
    journalRuntimeMaxUse = "32M";
    coredumpMaxUse = "64M";
  };
}
