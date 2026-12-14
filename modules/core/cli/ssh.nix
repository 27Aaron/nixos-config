{
  lib,
  ...
}:
{
  # Include 檔案在 store 屬 nobody,OpenSSH 10 會拒絕整份 ssh_config;見 WA-005。
  programs.ssh.systemd-ssh-proxy.enable = lib.mkDefault false;

  preservation'.user.directories = [
    {
      directory = ".ssh";
      mode = "0700";
    }
  ];
}
