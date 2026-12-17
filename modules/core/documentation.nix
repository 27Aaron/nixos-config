{
  documentation = {
    enable = false;
    # 上游 man-db 與 getty 未檢查 documentation.enable,須個別關閉。
    man.enable = false;
    nixos.enable = false;
  };

  hm' = {
    programs.man.enable = false;
    manual.manpages.enable = false;
  };
}
