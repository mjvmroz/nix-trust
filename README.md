# nix-trust

> [!IMPORTANT]
> This repository is retired and preserved for existing pinned revisions.
> The maintained trust module now lives in
> [`mjvmroz/mroz-nix`](https://github.com/mjvmroz/mroz-nix) as
> `nixosModules.trust`.

A deliberately small NixOS module that grants Michael Mroz administrator
access through a public SSH key. It is intended as the first audited conduit
onto hardware that is already physically trusted.

## Use

Add the flake at a reviewed full commit SHA:

```nix
{
  inputs.mroz-trust.url =
    "github:mjvmroz/nix-trust/0123456789abcdef0123456789abcdef01234567";

  outputs = { nixpkgs, mroz-trust, ... }: {
    nixosConfigurations.example = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        mroz-trust.nixosModules.default
        { mroz.trust.enable = true; }
      ];
    };
  };
}
```

Replace the example SHA with the revision you reviewed. Do not run a mutable
branch as root merely because it arrived over HTTPS.

The default module:

- creates the `mroz` normal user in `wheel`;
- installs the published SSH key for that user;
- enables OpenSSH while disabling password and keyboard-interactive login;
- disables direct root SSH;
- permits passwordless sudo for the trusted administrator.

Every policy choice is configurable:

```nix
mroz.trust = {
  enable = true;
  authorizedKeys = [
    "ssh-ed25519 AAAA... primary"
    "ssh-ed25519 AAAA... recovery"
  ];
  passwordlessSudo = false;
  rootAccess = false;
};
```

The public key identifies the administrator; it is not secret. This module
contains no host inventory, network topology, service configuration, private
flake input, or credential.
