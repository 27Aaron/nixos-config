{
  hm'.programs.zoxide = {
    enable = true;
  };

  preservation'.user.directories = [
    {
      directory = ".local/share/zoxide";
      mode = "0700";
    }
  ];
}
