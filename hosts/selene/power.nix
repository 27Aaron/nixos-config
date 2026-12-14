{
  services.logind.settings.Login = {
    # 短按電源鍵休眠;恢復位置由 systemd 寫入 EFI HibernateLocation,不須指定 resume_offset。
    HandlePowerKey = "hibernate";
  };
}
