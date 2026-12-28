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

  # 上游 home-manager-<user>.service 仅排在 systemd-user-sessions.service 前，未约束 linger 用户的
  # user@.service；tmpfs 根目录下并行启动会竞态漏启用户服务，见 WA-034。
  systemd.services."user@".after = [
    "home-manager-${utils.escapeSystemdPath vars.username}.service"
  ];

  preservation'.user.directories = [
    {
      directory = ".local/state/home-manager";
      mode = "0755";
    }
  ];
}
