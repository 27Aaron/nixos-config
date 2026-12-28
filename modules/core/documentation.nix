{
  documentation = {
    enable = false;
    # 上游 man-db 与 getty 未检查 documentation.enable，须逐项关闭。
    man.enable = false;
    nixos.enable = false;
  };

  hm' = {
    programs.man.enable = false;
    manual.manpages.enable = false;
  };
}
