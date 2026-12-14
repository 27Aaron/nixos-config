{
  lib,
  pkgs,
  nixosConfigurations,
}:
let
  cases = import ./security.nix { inherit lib; };

  # 套用全部案例至各主機;runTests 僅執行 test 開頭項目。
  tests = lib.concatMapAttrs (
    hostName: host:
    lib.mapAttrs' (name: case: lib.nameValuePair "test ${hostName} ${name}" (case host)) cases
  ) nixosConfigurations;

  failures = lib.debug.runTests tests;
in
# just check 使用 --no-build,須於求值階段 throw 才能攔截失敗。
if failures == [ ] then
  pkgs.writeText "eval-tests" (lib.concatLines (lib.attrNames tests))
else
  throw ''
    eval tests failed:
    ${lib.generators.toPretty { } failures}
  ''
