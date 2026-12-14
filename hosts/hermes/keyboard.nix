let
  keepRightControl = "rightcontrol";
in
{
  services.keyd.enable = true;

  # keyd 預設將右 Ctrl 併入左 Ctrl,此處以 keepRightControl 還原;見 WA-008。
  services.keyd.keyboards = {
    # 內建鍵盤(AT Translated Set 2 keyboard)。
    default = {
      ids = [ "0001:0001" ];
      settings = {
        main = {
          # Copilot 鍵(位於右 Ctrl)送出 meta+shift+F23,整組映射為右 Ctrl。
          "leftshift+leftmeta+f23" = keepRightControl;
          rightcontrol = keepRightControl;
          # 用 overloadt2 而非 overloadt:快速按 Caps+C 時,C 在 100 毫秒內放開也算按住。
          capslock = "overloadt2(caps, capslock, 100)";
        };
        caps = {
          c = "C-c";
          v = "C-v";
          z = "C-z";
        };
      };
    };

    # HHKB-Hybrid_2(藍牙):右側 ◇ 鍵送出 rightmeta,映射為右 Ctrl。
    hhkb = {
      ids = [ "04fe:0021" ];
      settings.main = {
        rightmeta = keepRightControl;
        rightcontrol = keepRightControl;
      };
    };

    # Razer Orochi V2(接收器):前側鍵複製、後側鍵貼上。
    # 接收器另外宣告了一個同 ID 的鍵盤介面,用 m: 只比對滑鼠。
    orochi = {
      ids = [ "m:1532:0094" ];
      settings.main = {
        mouse2 = "C-c";
        mouse1 = "C-v";
      };
    };
  };
}
