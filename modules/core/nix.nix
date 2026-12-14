{
  config,
  inputs,
  lib,
  vars,
  ...
}:
{
  nix = {
    channel.enable = false;

    # channels 已關。把 nixpkgs 釘在這份 lock,並停用全域 flake registry,
    # `nix run nixpkgs#...` 才用同一份 nixpkgs,也不必每次上網查 registry。
    registry.nixpkgs.flake = inputs.nixpkgs;

    optimise.automatic = true;
    settings = {
      flake-registry = "";
      builders-use-substitutes = true;
      experimental-features = [
        "nix-command"
        "flakes"
      ];

      # 刻意不把主要使用者列入 trusted-users:受信任的使用者可以停用簽章檢查、
      # 匯入任意 store 路徑,等同免密碼取得 root。部署以 root 連入,不需要它;
      # 專案 flake 的 nixConfig 快取會被忽略,第三方快取由使用它的模組各自登記。
      #
      # 只有 wheel 能連上 nix-daemon;服務帳號即使被攻破,也碰不到 daemon 的
      # 提權類漏洞。root 一律可連線。
      allowed-users = [ "@wheel" ];
    };
  };

  programs.nh = {
    enable = lib.mkDefault true;
    flake = lib.mkDefault "${config.users.users.${vars.username}.home}/nixos-config";

    # 以 nh 的定期清理取代 nix.gc,兩者同時啟用會觸發警告。
    clean = {
      enable = lib.mkDefault true;
      extraArgs = lib.mkDefault "--keep 8 --keep-since 14d";
    };
  };

  nixpkgs.config.allowUnfree = lib.mkDefault true;

  preservation'.user.directories = lib.mkIf config.hardware'.persistence.enable [
    ".local/share/nix"
    ".local/state/nix/profiles"
  ];
}
