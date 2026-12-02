{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.kurisu.os.iphone-control;
in
{
  options.kurisu.os.iphone-control = {
    enable = lib.mkEnableOption "iphone-control USB iOS automation daemon and CLI";

    package = lib.mkPackageOption pkgs "iphone-control" { };

    enableDaemon = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to run the iphone-control daemon as a systemd user service.";
    };

    user = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "sh1marin";
      description = ''
        Restrict the systemd user daemon to a single user; null allows any
        non-system user (!@system).
      '';
    };

    ddiDir = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      description = ''
        Optional local Developer Disk Image directory (ICTL_DDI_DIR) to avoid
        runtime GitHub downloads.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    services.usbmuxd.enable = true;

    environment.systemPackages = [ cfg.package ];

    systemd.user.services.iphone-control = lib.mkIf cfg.enableDaemon {
      description = "iphone-control daemon (iPhone over USB, MCP)";
      after = [ "network-online.target" ];
      wantedBy = [ "default.target" ];

      unitConfig.ConditionUser = if cfg.user != null then cfg.user else "!@system";

      path = [
        pkgs.coreutils
        pkgs.ffmpeg
        config.systemd.package
      ];

      environment = {
        MALLOC_ARENA_MAX = "2";
        ICTL_FFMPEG = lib.getExe pkgs.ffmpeg;
      }
      // lib.optionalAttrs (cfg.ddiDir != null) {
        ICTL_DDI_DIR = toString cfg.ddiDir;
      };

      serviceConfig = {
        ExecStart = "${lib.getExe cfg.package} daemon";
        EnvironmentFile = "-%h/.config/iphone-control/env";
        Restart = "on-failure";
        RestartSec = 10;
        TimeoutStopSec = 30;
        UMask = "0077";
        NoNewPrivileges = true;
      };
    };
  };
}
