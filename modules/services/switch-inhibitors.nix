{
  config,
  lib,
  ...
}:
let
  cfg = config.services'.switch-inhibitors;

  # systemd.network 產生的單元與 networkd 設定變更後,switch 可能在中途
  # 換掉遠端主機的網路;把產生檔案的 store 路徑當成版本字串比對。
  networkFiles = [
    "systemd/networkd.conf"
  ]
  ++ map (name: "systemd/network/${name}.network") (
    builtins.attrNames config.systemd.network.networks
  );
  present = lib.filter (name: builtins.hasAttr name config.environment.etc) networkFiles;
in
{
  options.services'.switch-inhibitors = {
    enable = lib.mkEnableOption "switch inhibitors for remotely deployed hosts";
  };

  config = lib.mkIf cfg.enable {
    # 這些元件變更後要重開機才完整生效;直接 switch 可能讓遠端主機失聯。
    # 改用 `just deploy <target> root@<host> boot`,重開機後再連。
    system.switch.inhibitors = {
      kernel = toString config.system.build.kernel;
      kernel-params = toString config.boot.kernelParams;
      kernel-modules = toString config.system.modulesTree;
      initrd = toString config.system.build.initialRamdisk;
      systemd = toString config.systemd.package;
    }
    // lib.genAttrs present (name: toString config.environment.etc.${name}.source);
  };
}
