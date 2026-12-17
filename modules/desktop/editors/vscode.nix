{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.vscode;

  # Electron 依 XDG_CURRENT_DESKTOP 偵測鑰匙圈,Umbriel 不在預設清單內須明指 libsecret。
  # NIXOS_OZONE_WL=1 時 nixpkgs 的 wrapper 已會附加 Wayland IME 旗標,避免重複傳入。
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
          # mutableUserSettings 合併不刪既有鍵,明寫 true 確保 activation 覆蓋 UI 關閉。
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
      {
        directory = ".config/Code";
        mode = "0700";
      }
      {
        directory = ".vscode";
        mode = "0700";
      }
      {
        directory = ".vscode-shared";
        mode = "0700";
      }
    ];
  };
}
