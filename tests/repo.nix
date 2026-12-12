{ lib }:
let
  root = ../.;
  read = path: builtins.readFile (root + "/${path}");

  # 取出所有符合正規表示式的子字串,例如 Markdown 連結與主機名稱。
  matches =
    pattern: text:
    lib.concatMap (part: if builtins.isList part then part else [ ]) (builtins.split pattern text);

  workarounds = read "WORKAROUNDS.md";
  # 只認表格列上的編號,文件其他段落提到的不算登記。
  workaroundIds = lib.unique (map rowId rows);

  nixFiles = lib.filter (path: lib.hasSuffix ".nix" (toString path)) (
    lib.filesystem.listFilesRecursive root
  );
  relative = path: lib.removePrefix (toString root + "/") (toString path);
  coreFiles = lib.filter (path: lib.hasPrefix "modules/core/" (relative path)) nixFiles;
  codeMentions = lib.concatMap (
    path:
    map (id: {
      inherit id;
      file = lib.removePrefix (toString root + "/") (toString path);
    }) (matches "(WA-[0-9]{3})" (builtins.readFile path))
  ) nixFiles;

  rows = lib.filter (line: lib.hasPrefix "| WA-" line) (lib.splitString "\n" workarounds);
  cells = row: map lib.trim (lib.splitString "|" row);
  rowId = row: builtins.elemAt (cells row) 1;
  rowLinks = row: matches "]\\(([^)]+)\\)" row;
  linkedFileMentions =
    row:
    lib.any (
      link:
      lib.hasSuffix ".nix" link
      && builtins.pathExists (root + "/${link}")
      && lib.hasInfix (rowId row) (builtins.readFile (root + "/${link}"))
    ) (rowLinks row);

  lock = builtins.fromJSON (read "flake.lock");
  rootInputs = [
    "disko"
    "fonts"
    "home-manager"
    "lanzaboote"
    "llm-agents"
    "magpie"
    "nagram"
    "nixpak"
    "nixpkgs"
    "nur-packages"
    "preservation"
    "sops-nix"
    "secrets"
  ];

  nixpakFiles = map relative (
    lib.filter (path: lib.hasPrefix "lib/nixpak/" (relative path)) nixFiles
  );
  lines = file: lib.splitString "\n" (read file);
  # 註解不算綁定,否則說明規則的文字會讓測試失敗。
  codeLines = file: lib.filter (line: !(lib.hasPrefix "#" (lib.trim line))) (lines file);

  # README 的主機表要與 hosts/ 目錄一致,新增或移除主機時才不會漏改;顯示名可大寫,
  # 比對前轉成小寫。
  hostDirs = lib.attrNames (
    lib.filterAttrs (
      name: type: type == "directory" && builtins.pathExists (root + "/hosts/${name}/default.nix")
    ) (builtins.readDir (root + "/hosts"))
  );
  documentedHosts = lib.unique (
    map lib.toLower (matches "[|] `([A-Za-z0-9-]+)` [|]" (read "README.md"))
  );
in
{
  # 每個 WA 編號都要有對應的表格列,而且該列連結的程式碼裡要提到它。
  workarounds-registered = {
    expr = {
      unregistered = lib.filter (mention: !builtins.elem mention.id workaroundIds) codeMentions;
      unlinked = lib.filter (row: !linkedFileMentions row) rows;
    };
    expected = {
      unregistered = [ ];
      unlinked = [ ];
    };
  };

  # 表格列要有位置、原因、移除條件與日期,否則移除條件會悄悄消失。
  workarounds-complete = {
    expr = lib.filter (
      row:
      let
        parts = cells row;
      in
      builtins.length parts != 7
      || lib.any (cell: cell == "") (lib.sublist 2 3 parts)
      || builtins.match "[0-9]{4}-[0-9]{2}-[0-9]{2}.*" (builtins.elemAt parts 5) == null
    ) rows;
    expected = [ ];
  };

  # 每個輸入都跟著同一份 nixpkgs;另外還原的 nixpkgs 不會拿到安全修正。
  # 新增輸入要同時更新這個清單,讓它經過一次審查。
  flake-inputs =
    let
      inputs = lock.nodes.root.inputs;
      followsNixpkgs =
        name:
        let
          node = lock.nodes.${name};
        in
        !(node ? inputs.nixpkgs) || builtins.isList node.inputs.nixpkgs;
      splitNixpkgs = lib.filter (name: name != "root" && !followsNixpkgs name) (lib.attrNames lock.nodes);
    in
    {
      expr = {
        added = lib.subtractLists rootInputs (lib.attrNames inputs);
        removed = lib.subtractLists (lib.attrNames inputs) rootInputs;
        splitNixpkgs = splitNixpkgs;
      };
      expected = {
        added = [ ];
        removed = [ ];
        splitNixpkgs = [ ];
      };
    };

  # core/ 的模組一律生效,原始碼裡不該出現 enable 選項;出現就代表放錯了層級。
  core-enable-options = {
    expr = map relative (
      lib.filter (path: lib.hasInfix "mkEnableOption" (builtins.readFile path)) coreFiles
    );
    expected = [ ];
  };

  readme-hosts = {
    expr = {
      undocumented = lib.subtractLists documentedHosts hostDirs;
      stale = lib.subtractLists hostDirs documentedHosts;
    };
    expected = {
      undocumented = [ ];
      stale = [ ];
    };
  };

  # 每個主機目錄都有 README,記錄硬體與韌體備忘;hosts/README.md 說這是必要檔案。
  hosts-have-readme = {
    expr = lib.filter (name: !builtins.pathExists (root + "/hosts/${name}/README.md")) hostDirs;
    expected = [ ];
  };

  # 沙箱只綁個別 socket,不綁整個 $XDG_RUNTIME_DIR,也不放行 systemd 的
  # 使用者管理器;否則沙箱內的程式能在外面執行指令。註解不列入判斷。
  sandbox-policy = {
    expr = {
      bareRuntimeDir = lib.concatMap (
        file:
        lib.filter (line: lib.hasInfix "runtimeDir" line && !lib.hasInfix "concat" line) (codeLines file)
      ) nixpakFiles;
      systemdBus = lib.filter (
        file: lib.any (line: lib.hasInfix "org.freedesktop.systemd1" line) (codeLines file)
      ) nixpakFiles;
    };
    expected = {
      bareRuntimeDir = [ ];
      systemdBus = [ ];
    };
  };
}
