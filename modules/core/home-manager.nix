{
  inputs,
  utils,
  vars,
  ...
}:
{
  imports = [ inputs.home-manager.nixosModules.home-manager ];

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "hm-bak";
  };

  hm' = {
    xdg.enable = true;
    home.stateVersion = vars.homeStateVersion;
  };

  # 上游 home-manager-<user>.service 僅排在 systemd-user-sessions.service 前,未約束 linger 使用者的
  # user@.service;tmpfs 根目錄下兩者並行會競態漏啟使用者服務,見 WA-034。
  systemd.services."user@".after = [
    "home-manager-${utils.escapeSystemdPath vars.username}.service"
  ];

  preservation'.user.directories = [
    ".local/state/home-manager"
  ];
}
