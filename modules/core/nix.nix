{
  config,
  inputs,
  lib,
  ...
}:
{
  options.core'.nix.allowedUnfree = lib.mkOption {
    type = lib.types.listOf lib.types.nonEmptyStr;
    default = [ ];
    description = "Package names allowed through nixpkgs.config.allowUnfreePredicate.";
  };

  config = {
    nixpkgs.config.allowUnfreePredicate =
      pkg: builtins.elem (lib.getName pkg) config.core'.nix.allowedUnfree;

    nix = {
      channel.enable = false;

      registry.nixpkgs.flake = inputs.nixpkgs;

      optimise.automatic = lib.mkDefault true;
      settings = {
        flake-registry = "";
        experimental-features = [
          "nix-command"
          "flakes"
        ];

        allowed-users = [ "@wheel" ];
      };
    };

    programs.nh = {
      enable = lib.mkDefault true;
      flake = lib.mkDefault "${config.user'.home}/.dotfiles";

      # 替代 nix.gc（同时启用会触发警告）。
      clean = {
        enable = lib.mkDefault true;
        extraArgs = lib.mkDefault "--keep 5 --keep-since 14d --keep-one";
      };
    };

    preservation'.user.directories = [
      ".dotfiles"
      ".local/share/nix"
    ];
  };
}
