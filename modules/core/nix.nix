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

    # 釘選 nixpkgs 至本 flake lock 並停用全域 registry,使 nix run nixpkgs#... 版本一致且不上網查詢。
    registry.nixpkgs.flake = inputs.nixpkgs;

    optimise.automatic = true;
    settings = {
      flake-registry = "";
      builders-use-substitutes = true;
      experimental-features = [
        "nix-command"
        "flakes"
      ];

      # 不將使用者列入 trusted-users(可關閉簽章並匯入任意 store 路徑,等同免密碼 root);
      # 僅允許 @wheel(與 root)連線 daemon,隔離遭入侵的服務帳號。
      allowed-users = [ "@wheel" ];
    };
  };

  programs.nh = {
    enable = lib.mkDefault true;
    flake = lib.mkDefault "${config.users.users.${vars.username}.home}/nixos-config";

    # 以 nh 定期清理取代 nix.gc(同時啟用會觸發警告)。
    clean = {
      enable = lib.mkDefault true;
      extraArgs = lib.mkDefault "--keep 8 --keep-since 14d";
    };
  };

  nixpkgs.config.allowUnfree = lib.mkDefault true;

  preservation'.user.directories = [
    {
      directory = ".local/share/nix";
      mode = "0700";
    }
    ".local/state/nix/profiles"
  ];
}
