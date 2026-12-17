{
  pkgs,
  ...
}:
{
  programs.fish = {
    enable = true;
    useBabelfish = true;
    # 系統未裝 man 手冊,且生成補全會覆蓋 Fish 內建補全。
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
    {
      directory = ".config/fish";
      mode = "0700";
    }
    {
      directory = ".local/share/fish";
      mode = "0700";
    }
  ];
}
