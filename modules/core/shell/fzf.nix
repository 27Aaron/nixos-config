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
    # 空字串停用 Ctrl-R 綁定,將歷史搜尋留給 Atuin。
    historyWidget.command = "";
  };
}
