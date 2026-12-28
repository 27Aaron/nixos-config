{
  lib,
  pkgs,
  nixosConfigurations,
}:
let
  cases = import ./security.nix { inherit lib; };

  # runTests 只执行 test 开头的用例。
  tests = lib.concatMapAttrs (
    hostName: host:
    lib.mapAttrs' (name: case: lib.nameValuePair "test ${hostName} ${name}" (case host)) cases
  ) nixosConfigurations;

  failures = lib.debug.runTests tests;
in
# just check 使用 --no-build，须在求值阶段 throw 才能拦截失败。
if failures == [ ] then
  pkgs.writeText "eval-tests" (lib.concatLines (lib.attrNames tests))
else
  throw ''
    eval tests failed:
    ${lib.generators.toPretty { } failures}
  ''
