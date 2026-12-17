{ hostName, ... }:
{
  networking = {
    inherit hostName;
    nftables.enable = true;
  };
}
