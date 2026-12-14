{
  hm'.programs.atuin = {
    enable = true;
    settings = {
      auto_sync = true;
      sync_frequency = "1m";
      keymap_mode = "auto";
      enter_accept = true;
      inline_height = 30;
      history_filter = [
        ''^\s+''
        ''^ls($|(\s+((-([a-zA-Z0-9]|-)+)|"(\.|[^/])[^"]*"|'(\.|[^/])*'|(\.|[^/\s-])[^\s]*))*\s*$)''
        ''^cd($|\s+('[^/][^']*'|"[^/][^"]*"|[^/\s'"][^\s]*))$''
        "/nix/store/.*"
        ''--cookie[=\s]+.+''
      ];
    };
  };

  preservation'.user.directories = [
    {
      directory = ".atuin";
      mode = "0700";
    }
    {
      directory = ".local/share/atuin";
      mode = "0700";
    }
  ];
}
