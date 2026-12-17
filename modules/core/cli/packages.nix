{ pkgs, ... }:
{
  hm'.home.packages = [
    pkgs.fd
    pkgs.jq
    pkgs.just
    pkgs.ripgrep

    pkgs.curl
    pkgs.socat
    pkgs.wget
  ];
}
