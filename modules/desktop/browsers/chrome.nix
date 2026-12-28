{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.chrome;

  enabledFeatures = lib.concatStringsSep "," [
    "WaylandWindowDecorations"
    "SecretPortalKeyProviderUseForEncryption"
    "WebRtcPipeWireCamera"
  ];

  chrome = pkgs.google-chrome.override {
    commandLineArgs = lib.concatStringsSep " " (
      [ "--enable-features=${enabledFeatures}" ]
      ++ lib.optionals config.desktop'.fcitx5.enable [
        "--enable-wayland-ime"
        "--wayland-text-input-version=3"
      ]
    );
  };
in
{
  options.desktop'.chrome.enable = lib.mkEnableOption "Google Chrome";

  config = lib.mkIf cfg.enable {
    core'.nix.allowedUnfree = [ "google-chrome" ];

    hm'.home.packages = [ chrome ];

    # Chrome 在目录内原子替换写文件，不可拆为单文件 bind mount。
    preservation'.user.directories = [
      ".config/google-chrome"
      # 缓存放持久卷，避免占用 tmpfs（可超 500M）。
      ".cache/google-chrome"
      # 新旧 NSS 证书库路径并存，两者均需保留。
      ".pki"
      ".local/share/pki"
    ];
  };
}
