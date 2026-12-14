{
  config,
  lib,
  vars,
  ...
}:
let
  cfg = config.desktop'."1password";
in
{
  options.desktop'."1password".enable = lib.mkEnableOption "the 1Password desktop app";

  # 不進 nixpak:瀏覽器整合依賴 setgid 包裝程式,系統驗證解鎖依賴 polkit,沙箱內皆無法運作。
  # 沙箱化瀏覽器不提供 native messaging;擴充使用 standalone,App 仍可獨立使用。
  config = lib.mkIf cfg.enable {
    programs._1password-gui = {
      enable = true;
      polkitPolicyOwners = [ vars.username ];
    };

    # 本機的加密保險庫副本、裝置金鑰與設定。
    preservation'.user.directories = [
      {
        directory = ".config/1Password";
        mode = "0700";
      }
    ];
  };
}
