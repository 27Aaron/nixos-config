{
  config,
  lib,
  pkgs,
  modulesPath,
  ...
}:
{
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";

  hardware'.lanzaboote.enable = true;

  boot = {
    kernelPackages = pkgs.linuxPackages_latest;
    kernelModules = [ "kvm-amd" ];

    kernelParams = [
      # EC 會送虛假喚醒,否則合蓋立刻醒;見 WA-028。
      "acpi.ec_no_wakeup=1"
      # 關閉 PSR,避免面板閃爍;見 WA-029。
      "amdgpu.dcdebugmask=0x10"
    ];

    # 隱藏韌體的 ACPI 錯誤,journal 仍有紀錄;見 WA-004。
    consoleLogLevel = 3;

    initrd.availableKernelModules = [
      "nvme"
      "xhci_pci"
      "thunderbolt"
      "usb_storage"
      "sd_mod"
    ];
  };

  hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
  hardware'.amdgpu.enable = true;
  hardware'.bluetooth.enable = true;
  hardware'.brightness.enable = true;
}
