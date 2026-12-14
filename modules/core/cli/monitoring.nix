{
  config,
  lib,
  pkgs,
  ...
}:
{
  hm'.home.packages = [
    pkgs.btop
    pkgs.ncdu
    pkgs.nload
  ];

  preservation'.user.directories = lib.mkIf config.hardware'.persistence.enable [ ".config/btop" ];
}
