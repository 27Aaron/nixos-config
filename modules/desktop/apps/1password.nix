{
  config,
  lib,
  ...
}:
let
  cfg = config.desktop'."1password";
in
{
  options.desktop'."1password".enable = lib.mkEnableOption "the 1Password desktop app";

  config = lib.mkIf cfg.enable {
    core'.nix.allowedUnfree = [ "1password" ];

    programs._1password-gui = {
      enable = true;
      polkitPolicyOwners = [ config.user'.name ];
    };

    preservation'.user.directories = [
      {
        directory = ".config/1Password";
        mode = "0700";
      }
    ];
  };
}
