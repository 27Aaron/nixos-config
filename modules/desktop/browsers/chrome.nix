{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.chrome;

  mkNixPak = inputs.nixpak.lib.nixpak {
    inherit (pkgs) lib;
    inherit pkgs;
  };

  # nixpkgs 的 Chrome wrapper 只在 NIXOS_OZONE_WL 設定時加 Wayland 旗標;
  # 沙箱沒有 X11 socket,所以 gui.nix 會設這個變數。Chrome 還需要 portal
  # Secret 才能加密 cookie,以及 PipeWire 相機。
  enabledFeatures = lib.concatStringsSep "," [
    "WaylandWindowDecorations"
    "SecretPortalKeyProviderUseForEncryption"
    "WebRtcPipeWireCamera"
  ];

  usernsPackage =
    pkgs.runCommandLocal "google-chrome-userns"
      {
        nativeBuildInputs = [ pkgs.makeWrapper ];
      }
      ''
        mkdir -p $out/bin
        makeWrapper ${pkgs.google-chrome}/bin/google-chrome $out/bin/google-chrome \
          --add-flags "--enable-features=${enabledFeatures}"
      '';

  sandboxed = mkNixPak {
    specialArgs = {
      google-chrome = usernsPackage;
    };
    config = { ... }: {
      imports = [ ../../../lib/nixpak/google-chrome.nix ];
    };
  };
in
{
  options.desktop'.chrome.enable = lib.mkEnableOption "Google Chrome";

  config = lib.mkIf cfg.enable {
    desktop'.fido2.enable = true;
    hm'.home.packages = [ sandboxed.config.env ];

    # 整個 profile 保留:Chrome 把使用者資料與可重建元件混放,
    # 且會在目錄內以原子替換方式寫檔。
    preservation'.user.directories = lib.mkIf config.hardware'.persistence.enable [
      {
        directory = ".config/google-chrome";
        mode = "0700";
      }

      # 快取放在持久卷以免佔用 tmpfs(可達 500M 以上)。
      {
        directory = ".cache/google-chrome";
        mode = "0700";
      }

      # NSS 共用憑證庫(Chrome 系程式使用),新舊路徑都保留,匯入的客戶端
      # 憑證才不會遺失。
      {
        directory = ".pki";
        mode = "0700";
      }
      {
        directory = ".local/share/pki";
        mode = "0700";
      }
    ];
  };
}
