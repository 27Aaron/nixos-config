{
  config,
  inputs,
  lib,
  vars,
  ...
}:
let
  sessionPath = config.home-manager.users.${vars.username}.home.sessionPath;
in
{
  imports = [ inputs.home-manager.nixosModules.home-manager ];

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "hm-bak";
  };

  hm' = {
    xdg.enable = true;

    home = {
      inherit (vars) username;
      homeDirectory = config.users.users.${vars.username}.home;

      stateVersion = vars.homeStateVersion;
      language.collate = "C.UTF-8";
    };

    # systemd --user 與圖形會話不載入 shell profile,同步將 sessionPath 寫入 environment.d。
    # environment.d 依檔名排序,較晚的 90-... 才能接續 NixOS 的 50-systemd-path.conf;
    # 追加於既有 PATH 之後,避免使用者可寫目錄遮蔽 /run/wrappers/bin 與系統二進位檔。
    xdg.configFile = lib.optionalAttrs (sessionPath != [ ]) {
      "environment.d/90-session-path.conf".text = ''
        PATH="''${PATH}:${lib.concatStringsSep ":" sessionPath}"
      '';
    };

    programs.home-manager.enable = true;
  };

  preservation'.user.directories = [
    ".local/state/home-manager"
  ];
}
