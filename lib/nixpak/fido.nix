{ pkgs, ... }:
let
  fidoDir = "/dev/fido-hidraw";
in
{
  bubblewrap = {
    package = import ./fido-bwrap.nix { inherit pkgs fidoDir; };
    bind.dev = [ fidoDir ];
    bind.ro = [
      "/sys/class/hidraw"
      "/run/udev/data"
      "/run/udev/control"
    ];
  };
}
