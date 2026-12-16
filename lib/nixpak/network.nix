{
  etc.sslCertificates.enable = true;

  # nixpak 上游在 network = true 且未啟用 pasta 時會自動唯讀綁定 /etc/resolv.conf 與 /etc/hosts。
  bubblewrap.network = true;
}
