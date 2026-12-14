{ pkgs, ... }:
{
  hm'.home.packages = [
    pkgs.dust
    pkgs.duf

    pkgs.fd
    pkgs.fzf
    pkgs.jq
    pkgs.ripgrep

    pkgs.curl
    pkgs.socat
    pkgs.wget
  ];
}
