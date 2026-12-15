{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.features.zeroclaw;

  codexAuthFile = "${config.home.homeDirectory}/.codex/auth.json";
  codexAuthInterval = "6h";

  sopsEnabled = config.features.sops.enable;

  environmentFiles = lib.optional (cfg.environmentFile != null) cfg.environmentFile;

  # Seed ZeroClaw's own encrypted secret store from sops, rather than handing
  # the daemon an environment variable it cannot share with the CLI. Both read
  # `config.toml`, so one write covers both. The value only ever reaches the
  # command line, never the Nix store.
  apiKeySeed = pkgs.writeShellApplication {
    name = "zeroclaw-seed-api-keys";
    runtimeInputs = [ cfg.package ];
    text = lib.concatMapStringsSep "\n" (entry: ''
      if ! zeroclaw config get ${lib.escapeShellArg entry.path} 2>/dev/null | grep -q '\*\*\*\*'; then
        zeroclaw config set --no-interactive ${lib.escapeShellArg entry.path} \
          "$(cat ${lib.escapeShellArg config.sops.secrets.${entry.secret}.path})"
      fi
    '') cfg.apiKeys;
  };

  # Units the daemon must not start before. Collected into one list so the two
  # sources cannot overwrite each other's Wants=/After=.
  daemonAfter = lib.optional cfg.codexAuth.enable "zeroclaw-codex-auth.service";

  codexAuthImport = pkgs.writeShellApplication {
    name = "zeroclaw-codex-auth-import";
    runtimeInputs = [
      cfg.package
      pkgs.jq
    ];
    text = ''
      # Leave token refresh to the Codex CLI by removing the refresh token.
      filtered="$RUNTIME_DIRECTORY/codex-auth.json"
      jq '{tokens: (.tokens | del(.refresh_token))}' ${lib.escapeShellArg codexAuthFile} > "$filtered"
      zeroclaw auth login --model-provider openai-codex --import "$filtered"
    '';
  };
in
{
  imports = [ ./options.nix ];

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.apiKeys == [ ] || sopsEnabled;
        message = ''
          features.zeroclaw.apiKeys reads its values from sops. Enable
          features.sops.enable, or seed the credentials with `zeroclaw config set`
          yourself.
        '';
      }
    ];

    sops.secrets = lib.genAttrs (map (entry: entry.secret) cfg.apiKeys) (_: { });

    home = {
      packages = [ cfg.package ];

      # Runs after sops-nix has decrypted, and only writes fields that are
      # still empty. `zeroclaw config set` rewrites config.toml, so this
      # deliberately happens outside any file the module links.
      activation.seedZeroclawApiKeys = lib.mkIf (cfg.apiKeys != [ ]) (
        lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          run ${lib.getExe apiKeySeed}
        ''
      );
    };

    systemd.user = {
      services = {
        zeroclaw = {
          Unit = {
            Description = "ZeroClaw agent daemon";
            Documentation = "https://docs.zeroclawlabs.ai/";
          }
          // lib.optionalAttrs (environmentFiles != [ ]) {
            ConditionPathExists = environmentFiles;
          }
          // lib.optionalAttrs (daemonAfter != [ ]) {
            # Ordering, not just co-scheduling: the key file has to exist, and
            # the daemon must never be the first side to refresh a token the
            # Codex CLI also holds.
            Wants = daemonAfter;
            After = daemonAfter;
          };

          Service = {
            Type = "simple";
            ExecStart = "${lib.getExe cfg.package} daemon";
            Restart = "always";
            RestartSec = 3;
            TimeoutStopSec = 15;
            Environment = [ "HOME=%h" ];
            NoNewPrivileges = true;
            PrivateTmp = true;
            RestrictSUIDSGID = true;
            RestrictRealtime = true;
            LockPersonality = true;
            SystemCallArchitectures = "native";
            UMask = "0077";
          }
          // lib.optionalAttrs (environmentFiles != [ ]) {
            EnvironmentFile = environmentFiles;
          };

          Install.WantedBy = [ "default.target" ];
        };

        zeroclaw-codex-auth = lib.mkIf cfg.codexAuth.enable {
          Unit = {
            Description = "Import the Codex CLI login into ZeroClaw";
            Documentation = "https://github.com/zeroclaw-labs/zeroclaw/issues/9492";
            ConditionPathExists = codexAuthFile;
          };

          Service = {
            Type = "oneshot";
            Environment = [ "HOME=%h" ];
            # The filtered copy is written here, on tmpfs, and removed when the
            # unit exits.
            RuntimeDirectory = "zeroclaw-codex-auth";
            RuntimeDirectoryMode = "0700";
            ExecStart = lib.getExe codexAuthImport;
          };
        };

      };

      timers.zeroclaw-codex-auth = lib.mkIf cfg.codexAuth.enable {
        Unit.Description = "Periodic Codex CLI login re-import for ZeroClaw";

        Timer = {
          # The service also runs at daemon start through the `After=` above, so
          # the first timed run is a full interval into the session rather than a
          # duplicate at login.
          OnStartupSec = codexAuthInterval;
          OnUnitActiveSec = codexAuthInterval;
          AccuracySec = "1m";
        };

        Install.WantedBy = [ "timers.target" ];
      };
    };
  };
}
