{
  systemd.sleep.settings.Sleep = {
    # 僅支援 s2idle(無 S3):電池合蓋先睡眠、一小時後休眠,接電合蓋維持睡眠;
    # 恢復位置由 systemd 寫入 EFI HibernateLocation。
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
