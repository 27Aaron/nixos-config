{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.development'.rust;
  tomlFormat = pkgs.formats.toml { };
  targetMount = config.hardware'.ramdisk.mounts.cargo-target;
  sccacheDir = "${config.user'.home}/.cache/sccache";

  buildConfig =
    lib.optionalAttrs cfg.targetRamdisk.enable {
      # 指向掛載點內的子目錄:cargo clean 會連同 target-dir 本身一起 rmdir,直指掛載點會失敗。
      target-dir = "${targetMount.where}/target";
    }
    // lib.optionalAttrs cfg.sccache.enable {
      rustc-wrapper = lib.getExe pkgs.sccache;
    };

  devDepsProfile =
    lib.optionalAttrs cfg.trimDevDebugInfo { debug = false; }
    // lib.optionalAttrs cfg.optimizeDevDeps { opt-level = 1; };

  devProfile =
    lib.optionalAttrs cfg.trimDevDebugInfo { debug = "line-tables-only"; }
    // lib.optionalAttrs (devDepsProfile != { }) { package."*" = devDepsProfile; };

  cargoConfig = {
    net.git-fetch-with-cli = true;
  }
  // lib.optionalAttrs (buildConfig != { }) { build = buildConfig; }
  // lib.optionalAttrs cfg.useMold {
    target."x86_64-unknown-linux-gnu".rustflags = [
      "-C"
      "link-arg=-fuse-ld=mold"
    ];
  }
  // lib.optionalAttrs (devProfile != { }) { profile.dev = devProfile; };

  sccacheEnv = {
    SCCACHE_DIR = sccacheDir;
    SCCACHE_CACHE_SIZE = cfg.sccache.cacheSize;
  };
in
{
  options.development'.rust = {
    enable = lib.mkEnableOption "Rust Cargo tuning, mold linker, sccache, and optional RAM disk target cache";

    useMold = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Use the mold linker for x86_64-unknown-linux-gnu builds.";
    };

    trimDevDebugInfo = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Trim dev-profile debuginfo (line-tables-only for workspace crates,
        disabled for third-party dependencies) to shrink target/ size and
        link I/O.
      '';
    };

    optimizeDevDeps = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Compile third-party dependencies at opt-level 1 in the dev profile for faster tests and dev binaries.";
    };

    sccache = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Cache compiled Rust crates across cleans and reboots with sccache.";
      };

      cacheSize = lib.mkOption {
        type = lib.types.nonEmptyStr;
        default = "10G";
        example = "20G";
        description = "Maximum on-disk cache size for sccache (SCCACHE_CACHE_SIZE).";
      };
    };

    targetRamdisk = {
      enable = lib.mkEnableOption "a tmpfs RAM disk for Cargo build artifacts via hardware'.ramdisk";

      size = lib.mkOption {
        type = lib.types.nonEmptyStr;
        default = "16G";
        example = "32G";
        description = "Maximum size of the Cargo target tmpfs RAM disk.";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    hm' = {
      home = {
        packages = [
          pkgs.cargo-clean-all
          pkgs.cargo-nextest
        ]
        ++ lib.optional cfg.useMold pkgs.mold
        ++ lib.optional cfg.sccache.enable pkgs.sccache;

        file.".cargo/config.toml".source = tomlFormat.generate "cargo-config.toml" cargoConfig;

        sessionVariables = lib.mkIf cfg.sccache.enable sccacheEnv;
      };

      # systemd --user 不載入 shell profile,同步寫入 environment.d 供編輯器與 rust-analyzer 使用。
      systemd.user.sessionVariables = lib.mkIf cfg.sccache.enable sccacheEnv;
    };

    hardware'.ramdisk = lib.mkIf cfg.targetRamdisk.enable {
      enable = lib.mkDefault true;
      mounts.cargo-target = {
        size = lib.mkDefault cfg.targetRamdisk.size;
        # Cargo 會在 target 目錄內執行 build.rs、proc-macro 與測試二進位,不可掛 noexec。
        exec = true;
      };
    };

    preservation'.user.directories = [
      {
        directory = ".cargo";
        mode = "0700";
      }
    ]
    ++ lib.optional cfg.sccache.enable {
      directory = ".cache/sccache";
      mode = "0700";
    };
  };
}
