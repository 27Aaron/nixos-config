{ config, lib, ... }:
{
  hm'.programs.zoxide = {
    enable = true;
  };

  preservation'.user.directories = lib.mkIf config.hardware'.persistence.enable [
    {
      directory = ".local/share/zoxide";
      mode = "0700";
    }
  ];
}
