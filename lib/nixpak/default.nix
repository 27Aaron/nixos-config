{ inputs, pkgs }:
let
  mkNixPak = inputs.nixpak.lib.nixpak {
    inherit (pkgs) lib;
    inherit pkgs;
  };
in
{
  # 封裝 Wayland 網路 GUI 程式的共用沙箱;fido 開啟過濾後的 FIDO hidraw 裝置存取。
  mkGuiApp =
    {
      fido ? false,
      config,
    }:
    (mkNixPak {
      config = {
        imports = [
          config
          ./gui.nix
          ./network.nix
        ]
        ++ pkgs.lib.optional fido ./fido.nix;
      };
    }).config.env;
}
