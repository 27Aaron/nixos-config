{
  inputs,
  vars,
  ...
}:
{
  imports = [ inputs.home-manager.nixosModules.home-manager ];

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "hm-bak";
  };

  hm' = {
    xdg.enable = true;
    home.stateVersion = vars.homeStateVersion;
  };

  preservation'.user.directories = [
    ".local/state/home-manager"
  ];
}
