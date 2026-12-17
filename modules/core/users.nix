{
  config,
  inputs,
  vars,
  ...
}:
let
  hashedPasswordFile = config.sops.secrets.hashedPassword.path;
in
{
  sops.secrets.hashedPassword = {
    sopsFile = "${inputs.secrets}/users/hashed-password.yaml";
    neededForUsers = true;
  };

  users.mutableUsers = false;

  users.users = {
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
