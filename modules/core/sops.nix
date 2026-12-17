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

  # 須為無密語 ed25519(見 WA-016);持久化主機直讀 /persistent,避免早於 ~/.ssh bind mount。
  sops.age.sshKeyPaths = [
    "${keyPrefix}${home}/.ssh/id_ed25519"
  ];
}
