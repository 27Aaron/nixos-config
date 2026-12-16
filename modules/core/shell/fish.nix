{
  pkgs,
  ...
}:
{
  programs.fish = {
    enable = true;
    useBabelfish = true;
    # 系統已停用 man 手冊;關閉 man 補全生成可省建置時間,亦避免覆蓋 Fish 內建補全。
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
