{ config, ... }:
{
  imports = [
    ./full.nix
    ./lite.nix
  ];

  assertions = [
    {
      assertion = !config.services'.mihomo.enable || !config.services'.mihomo-lite.enable;
      message = "services'.mihomo and services'.mihomo-lite both manage mihomo; enable one of them.";
    }
  ];
}
