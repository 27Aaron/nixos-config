{
  systemd.sleep.settings.Sleep = {
    # 仅支持 s2idle（无 S3）：电池合盖先睡眠一小时再休眠，接电合盖维持睡眠；
    # 恢复位置由 systemd 写入 EFI HibernateLocation。
    AllowSuspendThenHibernate = "yes";
    HibernateMode = "shutdown";
    HibernateOnACPower = "no";
    HibernateDelaySec = "1h";
  };

  services.logind.settings.Login = {
    HandleLidSwitch = "suspend-then-hibernate";
    HandleLidSwitchExternalPower = "suspend";
    HandleLidSwitchDocked = "ignore";
  };
}
