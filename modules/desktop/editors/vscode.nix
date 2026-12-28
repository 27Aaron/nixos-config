{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.vscode;

  # Electron 按 XDG_CURRENT_DESKTOP 探测密钥环，Niri 不在默认列表内须显式指定 libsecret。
  # NIXOS_OZONE_WL=1 时 nixpkgs wrapper 已附加 Wayland IME 参数，避免重复传入。
  needsWaylandImeFlags =
    config.desktop'.fcitx5.enable && (config.environment.sessionVariables.NIXOS_OZONE_WL or "") != "1";

  commandLineArgs = lib.concatStringsSep " " (
    lib.optional config.services.gnome.gnome-keyring.enable "--password-store=gnome-libsecret"
    ++ lib.optionals needsWaylandImeFlags [
      "--enable-wayland-ime"
      "--wayland-text-input-version=3"
    ]
  );
in
{
  options.desktop'.vscode.enable = lib.mkEnableOption "Visual Studio Code";

  config = lib.mkIf cfg.enable {
    core'.nix.allowedUnfree = [ "vscode" ];

    hm'.programs.vscode = {
      enable = true;
      package = lib.mkIf (commandLineArgs != "") (pkgs.vscode.override { inherit commandLineArgs; });

      profiles.default = {
        mutableUserSettings = true;
        enableUpdateCheck = false;
        enableExtensionUpdateCheck = false;

        userSettings = {
          # mutableUserSettings 合并时不删已有键，显式写 true 确保激活时覆盖 UI 关闭。
          "security.workspace.trust.enabled" = true;
          "extensions.autoUpdate" = false;
          "telemetry.telemetryLevel" = "off";
        };

        extensions = [
          pkgs.vscode-extensions.jnoortheen.nix-ide

          pkgs.vscode-extensions.arrterian.nix-env-selector
          pkgs.vscode-extensions.mkhl.direnv

          pkgs.vscode-extensions.catppuccin.catppuccin-vsc
          pkgs.vscode-extensions.pkief.material-icon-theme
        ];
      };
    };

    preservation'.user.directories = [
      ".config/Code"
      ".vscode"
      ".vscode-shared"
    ];
  };
}
