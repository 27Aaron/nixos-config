{ pkgs, ... }:
{
  imports = [
    ./hardware.nix
    ./storage.nix
  ];

  core'.nix.allowedUnfree = [ "XiaoMi/xiaomi_home" ];

  hardware' = {
    bluetooth.enable = true;
    persistence.enable = true;
    zram.enable = true;
  };

  profiles'.server.enable = true;

  services' = {
    home-assistant = {
      enable = true;
      homekit.enable = true;
      customComponents = [
        pkgs.home-assistant-custom-components.xiaomi_home
      ];
      # 8 GB eMMC 拉長至 5 分鐘批次落盤,兼顧閃存壽命與歷史曲線即時性。
      recorder.commitInterval = 300;
    };
    networkmanager.enable = true;
  };

  system.stateVersion = "26.11";
}
