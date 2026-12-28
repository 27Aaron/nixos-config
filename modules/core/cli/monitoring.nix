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

  preservation'.user.directories = [
    {
      directory = ".config/btop";
      mode = "0755";
    }
  ];
}
