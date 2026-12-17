{
  config,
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

    home = {
      inherit (vars) username;
      homeDirectory = config.users.users.${vars.username}.home;

      stateVersion = vars.homeStateVersion;
    };
  };

  preservation'.user.directories = [
    ".local/state/home-manager"
  ];
}
