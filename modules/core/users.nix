{
  config,
  inputs,
  vars,
  ...
}:
let
  # 雜湊以 sops 加密存於 nix-secrets,於建立帳號前解密至 /run/secrets-for-users,
  # 不經全域可讀的 /nix/store;解密失敗時由開機選單切回上一代復原。
  hashedPasswordFile = config.sops.secrets.hashedPassword.path;
in
{
  sops.secrets.hashedPassword = {
    sopsFile = "${inputs.secrets}/users/hashed-password.yaml";
    neededForUsers = true;
  };

  users.mutableUsers = false;

  users.users = {
    # root 公鑰供遠端部署(rootLogin)與救援使用;其餘主機 sshd 禁止 root 登入。
    root = {
      inherit hashedPasswordFile;
      openssh.authorizedKeys.keys = vars.sshAuthorizedKeys;
    };

    ${vars.username} = {
      isNormalUser = true;
      extraGroups = [ "wheel" ];
      inherit hashedPasswordFile;
      openssh.authorizedKeys.keys = vars.sshAuthorizedKeys;
    };
  };
}
