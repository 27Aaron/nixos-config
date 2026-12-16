{
  documentation = {
    enable = false;
    man.enable = false;
    nixos.enable = false;
    doc.enable = false;
    info.enable = false;
  };

  hm' = {
    programs.man.enable = false;
    manual.manpages.enable = false;
  };
}
