{
  pkgs,
  ...
}:
{
  hm'.home.packages = [
    pkgs.btop
    pkgs.fastfetch-unwrapped
    pkgs.ncdu
    pkgs.nload
  ];

  preservation'.user.directories = [ ".config/btop" ];
}
