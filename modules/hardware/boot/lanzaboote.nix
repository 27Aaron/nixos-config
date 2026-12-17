{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.hardware'.lanzaboote;
  pkiBundle = "/var/lib/sbctl";
in
{
  imports = [ inputs.lanzaboote.nixosModules.lanzaboote ];

  options.hardware'.lanzaboote.enable = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = ''
      Whether to enable Secure Boot via lanzaboote (replaces
      hardware'.systemd-boot). Keys are created and enrolled with sbctl;
      see SECURITY.md.
    '';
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
      inherit pkiBundle;
      configurationLimit = lib.mkDefault 5;
      settings = {
        # 上游繼承 systemd-boot.editor(預設開啟)。
        editor = lib.mkDefault false;
        console-mode = lib.mkDefault "max";
      };
    };

    environment.systemPackages = [ pkgs.sbctl ];

    preservation'.os.directories = [
      {
        directory = pkiBundle;
        mode = "0700";
      }
    ];
  };
}
