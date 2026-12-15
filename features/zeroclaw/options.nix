{
  inputs,
  lib,
  pkgs,
  ...
}:
{
  options.features.zeroclaw = {
    enable = lib.mkEnableOption "ZeroClaw agent daemon";

    package = lib.mkOption {
      type = lib.types.package;
      default = inputs.nix-packages.packages.${pkgs.stdenv.hostPlatform.system}.zeroclaw-full;
      defaultText = lib.literalExpression "inputs.nix-packages.packages.\${system}.zeroclaw-full";
      description = ''
        Package providing the `zeroclaw` binary.

        Defaults to the `zeroclaw-full` build rather than nixpkgs' own, which
        compiles with Cargo's default features and so leaves out every channel
        outside the lean `default-channels` bundle — WeChat among them. The
        full build also ships shell completions and the gateway's web
        dashboard.
      '';
    };

    apiKeys = lib.mkOption {
      type = lib.types.listOf (
        lib.types.submodule {
          options = {
            path = lib.mkOption {
              type = lib.types.str;
              example = "providers.models.opencode.model.api_key";
              description = "Dotted config path of the credential field to fill.";
            };

            secret = lib.mkOption {
              type = lib.types.str;
              example = "opencode_api_key";
              description = "Name of the sops secret holding the raw value.";
            };
          };
        }
      );
      default = [ ];
      description = ''
        Credentials to seed into ZeroClaw's own encrypted store at activation.

        Set `features.sops.defaultSopsFile` or the corresponding
        `sops.secrets.<name>.sopsFile` to the encrypted source file.

        Each entry runs `zeroclaw config set` once, which encrypts the value
        into `config.toml` under the config directory's `.secret_key`. Both the
        daemon and the CLI read that file, so unlike a systemd
        `EnvironmentFile=` this makes one credential work for both, and edits
        made later through the gateway persist instead of being masked back out
        on save.

        The write is skipped when the field already holds a value, so a switch
        does not re-encrypt on every activation. To rotate, clear the field
        first.

        The value passes through the seeding process's command line, so it is
        briefly visible in `/proc` to processes running as the same user. It
        never reaches the Nix store.
      '';
    };

    environmentFile = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      example = lib.literalExpression "config.sops.secrets.zeroclaw_env.path";
      description = ''
        Optional `KEY=VALUE` file loaded via systemd `EnvironmentFile=`, for
        variables of your own.

        Values such as `ZEROCLAW_providers__models__anthropic__home__api_key=…`
        override the matching config path at load time and are never persisted
        to disk — but they reach only the daemon, not the CLI, and
        `Config::save()` masks them back to the on-disk value. Prefer
        {option}`apiKeys` for credentials.
      '';
    };

    codexAuth.enable = lib.mkEnableOption "periodic Codex CLI login import into ZeroClaw";
  };
}
