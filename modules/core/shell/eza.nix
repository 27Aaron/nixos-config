{
  hm' = {
    programs.eza = {
      enable = true;
      git = true;
      icons = "auto";
    };

    home.shellAliases.ll = "eza -lah";
  };
}
