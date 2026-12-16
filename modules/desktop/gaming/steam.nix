{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.steam;
in
{
  options.desktop'.steam = {
    enable = lib.mkEnableOption "the Steam client";
  };

  config = lib.mkIf cfg.enable {
    # 維持上游預設,不開 Remote Play 與區網傳輸防火牆埠。
    programs.steam = {
      enable = true;

      protontricks.enable = true;

      # extest 將 X11 的 Steam Input 事件轉成 uinput,使 Wayland 下手把可操作桌面。
      extest.enable = true;

      # 覆寫預設系統字型(霞鶩文楷),改以文泉驛正黑顯示 Steam 介面;其餘系統字型維持不變。
      fontPackages = [
        pkgs.wqy_zenhei
      ]
      ++ lib.filter (
        p: lib.types.package.check p && !(lib.hasPrefix "lxgw-wenkai" (lib.getName p))
      ) config.fonts.packages;

      # DW-Proton 含額外反作弊與遊戲修補(鳴潮、星穹鐵道等);GE-Proton 作為一般遊戲備援。
      extraCompatPackages = [
        pkgs.dwproton-bin
        pkgs.proton-ge-bin
      ];
    };

    # .local/share/Steam 含本體、憑證與 Proton prefix;.steam 為指向它的連結與 registry.vdf。
    # 遊戲庫可移至主機的 /games 子磁碟區,避免進入 @persistent 快照。
    preservation'.user.directories = [
      {
        directory = ".local/share/Steam";
        mode = "0700";
      }
      {
        directory = ".steam";
        mode = "0700";
      }
    ];
  };
}
