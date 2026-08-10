{ config, lib, ... }:

let
  cfg = config.mroz.trust;
in
{
  options.mroz.trust = {
    enable = lib.mkEnableOption "Michael Mroz's SSH trust bootstrap";

    user = lib.mkOption {
      type = lib.types.str;
      default = "mroz";
      description = "Administrator account that receives the trusted SSH keys.";
    };

    authorizedKeys = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJRQgKmvXGkbgTLFTCT0gtm6/fojgXcJhfcvNW2n6+WB"
      ];
      description = "SSH public keys trusted for administrator access.";
    };

    passwordlessSudo = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Allow the trusted administrator to use sudo without a password.";
    };

    rootAccess = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Also install the trusted keys for direct root SSH access.";
    };
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        users.users.${cfg.user} = {
          isNormalUser = true;
          extraGroups = [ "wheel" ];
          openssh.authorizedKeys.keys = cfg.authorizedKeys;
        };

        services.openssh = {
          enable = true;
          settings = {
            KbdInteractiveAuthentication = lib.mkDefault false;
            PasswordAuthentication = lib.mkDefault false;
            PermitRootLogin = lib.mkDefault (if cfg.rootAccess then "prohibit-password" else "no");
          };
        };
      }

      (lib.mkIf cfg.passwordlessSudo {
        security.sudo.extraRules = [
          {
            users = [ cfg.user ];
            commands = [
              {
                command = "ALL";
                options = [ "NOPASSWD" ];
              }
            ];
          }
        ];
      })

      (lib.mkIf cfg.rootAccess {
        users.users.root.openssh.authorizedKeys.keys = cfg.authorizedKeys;
      })
    ]
  );
}
