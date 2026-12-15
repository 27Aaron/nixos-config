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
    enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Whether to enable Secure Boot via lanzaboote (replaces
        hardware'.systemd-boot). Keys are created and enrolled with sbctl;
        see SECURITY.md.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !config.boot.loader.systemd-boot.enable;
        message = "hardware'.lanzaboote replaces systemd-boot; disable hardware'.systemd-boot.";
      }
      {
        assertion = !config.boot.loader.grub.enable;
        message = "hardware'.lanzaboote and hardware'.grub are exclusive bootloaders.";
      }
    ];

    boot.loader.timeout = lib.mkDefault 2;

    boot.lanzaboote = {
      enable = true;
      pkiBundle = "/var/lib/sbctl";
      configurationLimit = lib.mkDefault 5;
      # 預設繼承 systemd-boot 選項,上游 editor 預設為開啟。
      settings = {
        editor = lib.mkDefault false;
        console-mode = lib.mkDefault "max";
      };
    };

    environment.systemPackages = [ pkgs.sbctl ];

    # 持久化簽章金鑰以供下次 rebuild 簽章;私鑰僅限 root 讀取。
    preservation'.os.directories = [
      {
        directory = "/var/lib/sbctl";
        mode = "0700";
      }
    ];
  };
}
