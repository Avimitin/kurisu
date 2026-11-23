# The meka HTTP API daemon. It binds loopback only: mekabridge is the only
# client, so there is no external API or bundled web frontend.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    types
    optionalString
    ;
  cfg = config.kurisu.os.meka;

  # Every subsystem takes one read and one write scope. The API is local-only,
  # but grant a full set in case an operator adds a client.
  allScopes = [
    "sessions:r"
    "sessions:w"
    "skills:r"
    "skills:w"
    "memory:r"
    "memory:w"
    "schedule:r"
    "schedule:w"
    "mcp:r"
    "mcp:w"
  ];

  # Written to /etc/meka/config.toml. The bearer token lives in a separate
  # file (cfg.tokenFile, by default /etc/meka/token) so no secret is copied
  # into the world-readable Nix store. The file itself is supplied by the
  # operator (e.g. a systemd-nspawn bind mount), not by this module.
  mekaConfig = ''
    [permissions]
    default = "unrestricted"

    [serve]
    bind = "${cfg.bindAddress}:${toString cfg.port}"
    ${optionalString (cfg.streamReattachGrace != null) ''
      stream_reattach_grace = ${builtins.toJSON cfg.streamReattachGrace}
    ''}
    ${optionalString (cfg.corsAllowedOrigins != [ ]) ''
      cors_allowed_origins = ${builtins.toJSON cfg.corsAllowedOrigins}
    ''}

    [[serve.tokens]]
    token_file = ${builtins.toJSON cfg.tokenFile}
    description = "meka"
    scopes = ${builtins.toJSON allScopes}
  '';
in
{
  options.kurisu.os.meka = {
    enable = mkEnableOption "the meka AI agent HTTP service";

    port = mkOption {
      type = types.port;
      default = 8080;
      description = "Port the meka HTTP API listens on.";
    };

    bindAddress = mkOption {
      type = types.str;
      default = "127.0.0.1";
      description = ''
        Address the meka HTTP API listens on. The default keeps it reachable
        only from the local machine, which is where mekabridge connects.
      '';
    };

    streamReattachGrace = mkOption {
      type = types.nullOr types.str;
      default = null;
      description = ''
        How long a streaming HTTP turn continues after its client disconnects.
        Null keeps meka's 30-second default.
      '';
    };

    configDir = mkOption {
      type = types.str;
      default = "/etc/meka";
      description = "Directory containing meka's config.toml; CLI edits require it to be writable.";
    };

    tokenFile = mkOption {
      type = types.str;
      default = "/etc/meka/token";
      description = ''
        Path to a file containing the meka API bearer token (one line,
        trimmed). The token is referenced from `meka/config.toml`, so the
        secret itself never enters the Nix store. Keep this as a quoted
        string (e.g. "/etc/meka/token") rather than an unquoted path literal
        so it is not copied into the store.
      '';
    };

    corsAllowedOrigins = mkOption {
      type = types.listOf types.str;
      default = [ ];
      description = ''
        Browser origins allowed to call the API cross-origin. Empty (the
        default) means no CORS headers, which is expected for a loopback-only
        API with no browser client.
      '';
    };
  };

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.tokenFile != "";
        message = "kurisu.os.meka.tokenFile must point at a file containing the API bearer token.";
      }
    ];

    environment.etc."meka/config.toml".text = mekaConfig;

    # A normal root-permission systemd service. Containment (user namespaces,
    # networking, token bind-mount) is an outer-boundary concern handled by
    # whatever runs this system (e.g. systemd-nspawn), not by the service.
    systemd.services.meka = {
      description = "meka serve (HTTP API)";
      after = [ "network.target" ];
      wants = [ "network.target" ];
      wantedBy = [ "multi-user.target" ];

      # shell_execute invokes `sh` by name, so it must be on the service's
      # PATH (the interactive system profile is not inherited by systemd).
      path = [ pkgs.bashInteractive ];

      environment = {
        MEKA_CONFIG_DIR = cfg.configDir;
        MEKA_DATA_DIR = "/var/lib/meka";
        RUST_LOG = "meka=info";
      };

      serviceConfig = {
        ExecStart = "${pkgs.meka}/bin/meka serve";
        Restart = "on-failure";
        RestartSec = "5s";
        StateDirectory = "meka";
        StateDirectoryMode = "0700";
        User = "root";
        Group = "root";
      };
    };
  };
}
