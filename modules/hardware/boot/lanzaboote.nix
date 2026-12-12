{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.hardware'.lanzaboote;
in
{
  imports = [ inputs.lanzaboote.nixosModules.lanzaboote ];

  options.hardware'.lanzaboote = {
    enable = lib.mkEnableOption ''
      Secure Boot through lanzaboote, which installs signed systemd-boot stubs and
      replaces hardware'.systemd-boot. Keys are created and enrolled by hand with sbctl;
      see the Secure Boot section of SECURITY.md
    '';
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !config.boot.loader.systemd-boot.enable;
        message = "hardware'.lanzaboote replaces systemd-boot; disable hardware'.systemd-boot.";
      }
    ];

    boot.lanzaboote = {
      enable = true;
      pkiBundle = "/var/lib/sbctl";
      configurationLimit = lib.mkDefault 8;
      # 新 generation 開機失敗三次就跳過,退回上一代。
      bootCounting.initialTries = lib.mkDefault 3;
      # 預設沿用 systemd-boot 的選項,而上游的 editor 預設是開啟。
      settings = {
        editor = lib.mkDefault false;
        console-mode = lib.mkDefault "max";
      };
    };

    # systemd-bless-boot 在 boot-complete.target 到達後才把這個 entry 標記為
    # 成功;等到 multi-user 才表示 systemd 與基本服務已經起來。
    systemd.targets.boot-complete.after = [ "multi-user.target" ];

    environment.systemPackages = [ pkgs.sbctl ];

    # 根目錄是 tmpfs,金鑰不保留的話下次 rebuild 就無法簽章;私鑰只限 root 讀取。
    preservation'.os.directories = lib.mkIf config.hardware'.persistence.enable [
      {
        directory = "/var/lib/sbctl";
        mode = "0700";
      }
    ];
  };
}
