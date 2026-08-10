{
  description = "Minimal audited SSH trust bootstrap for Michael Mroz";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      trustModule = import ./modules/trust.nix;
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      formatterSystems = systems ++ [
        "aarch64-darwin"
      ];
    in
    {
      nixosModules = {
        default = trustModule;
        trust = trustModule;
      };

      checks = nixpkgs.lib.genAttrs systems (
        system:
        let
          evaluated = nixpkgs.lib.nixosSystem {
            inherit system;
            modules = [
              trustModule
              {
                mroz.trust.enable = true;
                system.stateVersion = "26.05";
              }
            ];
          };
          config = evaluated.config;
          key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJRQgKmvXGkbgTLFTCT0gtm6/fojgXcJhfcvNW2n6+WB";
          recoveryKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIRecoveryKeyForEvaluationOnly";
          rotated = nixpkgs.lib.nixosSystem {
            inherit system;
            modules = [
              trustModule
              {
                mroz.trust = {
                  enable = true;
                  user = "recovery-admin";
                  authorizedKeys = [ recoveryKey ];
                  passwordlessSudo = false;
                  rootAccess = true;
                };
                system.stateVersion = "26.05";
              }
            ];
          };
        in
        {
          module-evaluation =
            assert config.users.users.mroz.isNormalUser;
            assert builtins.elem key config.users.users.mroz.openssh.authorizedKeys.keys;
            assert config.services.openssh.settings.PasswordAuthentication == false;
            assert config.services.openssh.settings.PermitRootLogin == "no";
            assert rotated.config.users.users.recovery-admin.openssh.authorizedKeys.keys == [ recoveryKey ];
            assert rotated.config.users.users.root.openssh.authorizedKeys.keys == [ recoveryKey ];
            assert rotated.config.services.openssh.settings.PermitRootLogin == "prohibit-password";
            evaluated.pkgs.runCommand "nix-trust-module-evaluation" { } "touch $out";
        }
      );

      formatter = nixpkgs.lib.genAttrs formatterSystems (
        system: nixpkgs.legacyPackages.${system}.nixfmt-tree
      );
    };
}
