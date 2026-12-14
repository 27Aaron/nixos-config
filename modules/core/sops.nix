{
  config,
  inputs,
  vars,
  ...
}:
let
  home = config.users.users.${vars.username}.home;
  keyPrefix = if config.hardware'.persistence.enable then "/persistent" else "";
in
{
  imports = [ inputs.sops-nix.nixosModules.sops ];

  # 供 users.nix 解密密碼,故一律啟用;須為無密語 ed25519(風險見 WA-016)。
  # 開啟持久化時直接讀 /persistent 副本,避免解密早於 ~/.ssh bind mount。
  sops.age.sshKeyPaths = [
    "${keyPrefix}${home}/.ssh/id_ed25519"
  ];
}
