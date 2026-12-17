{ inputs }:

let
  inherit (inputs.nixpkgs) lib;
  lib' = import ../lib { inherit lib; };

  vars = import ../vars;
  sharedModules = lib'.listModules ../modules;

  hostsIn =
    dir:
    lib.filterAttrs (
      name: type: type == "directory" && builtins.pathExists (dir + "/${name}/default.nix")
    ) (builtins.readDir dir);

  mkNixos =
    name: _:
    lib.nixosSystem {
      specialArgs = {
        hostName = name;
        inherit inputs lib' vars;
      };
      modules = sharedModules ++ [ ./${name} ];
    };
in
{
  nixosConfigurations = lib.mapAttrs mkNixos (hostsIn ./.);
}
