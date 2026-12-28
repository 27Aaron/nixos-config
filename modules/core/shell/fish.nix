{
  pkgs,
  ...
}:
{
  programs.fish = {
    enable = true;
    useBabelfish = true;
    # 未装 man 手册，且生成补全会覆盖 Fish 内置补全。
    generateCompletions = false;
    interactiveShellInit = ''
      fish_vi_key_bindings
    '';
  };

  user'.shell = pkgs.fish;

  hm'.programs.fish = {
    enable = true;
    generateCompletions = false;
    interactiveShellInit = ''
      set -g fish_greeting
    '';
  };

  preservation'.user.directories = [
    ".config/fish"
    ".local/share/fish"
  ];
}
