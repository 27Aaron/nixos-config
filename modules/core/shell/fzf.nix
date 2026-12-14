{
  lib,
  pkgs,
  ...
}:
{
  hm'.programs.fzf = {
    enable = true;
    defaultCommand = "${lib.getExe pkgs.fd} --type f --hidden --exclude .git";
    fileWidget.command = "${lib.getExe pkgs.fd} --type f --hidden --exclude .git";
    changeDirWidget.command = "${lib.getExe pkgs.fd} --type d --hidden --exclude .git";
    # 空字串停用 Ctrl-R 綁定,把歷史搜尋留給 Atuin;這是 Home Manager fzf 模組支援的做法。
    historyWidget.command = "";
  };
}
