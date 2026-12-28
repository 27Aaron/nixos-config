{
  lib,
  ...
}:
{
  # Include 文件在 store 中属 nobody，OpenSSH 10 会拒绝整份 ssh_config，见 WA-005。
  programs.ssh.systemd-ssh-proxy.enable = lib.mkDefault false;

  preservation'.user.directories = [ ".ssh" ];
}
