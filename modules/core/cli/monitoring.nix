{
  pkgs,
  ...
}:
{
  hm'.home.packages = [
    pkgs.btop
    pkgs.ncdu
    pkgs.nload
  ];

  preservation'.user.directories = [ ".config/btop" ];
}
