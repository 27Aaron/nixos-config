{ lib }:
let
  listModules =
    dir:
    lib.pipe (builtins.readDir dir) [
      (lib.filterAttrs (name: _: name != "default.nix"))
      (lib.mapAttrsToList (
        name: type:
        let
          path = dir + "/${name}";
          isNixDir = builtins.pathExists (path + "/default.nix");
          isNixFile = type == "regular" && lib.hasSuffix ".nix" name;
        in
        if type == "directory" then
          if isNixDir then path else listModules path
        else
          lib.optional isNixFile path
      ))
      lib.flatten
    ];
  systemdHardening = import ./systemd-hardening.nix { inherit lib; };
  mkWaitForAddress = pkgs: import ./wait-for-address.nix { inherit lib pkgs; };
in
{
  inherit listModules systemdHardening mkWaitForAddress;
}
