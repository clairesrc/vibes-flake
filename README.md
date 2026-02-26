# vibes-flake

Nix flake for [Vibes](https://github.com/rcarmo/vibes) - A mobile-focused chat app for coding agents via the ACP protocol, tuned for the Pi coding agent.

## Usage

### Run directly

```bash
# Run vibes with default settings
nix run github:clairesrc/vibes-flake

# Run vibes-pi (preconfigured for Pi agent mode)
nix run github:clairesrc/vibes-flake#vibes-pi
```

### Install to profile

```bash
nix profile install github:clairesrc/vibes-flake
```

### Development shell

```bash
nix develop github:clairesrc/vibes-flake
```

### NixOS Module

Add to your NixOS configuration:

```nix
{
  inputs.vibes-flake.url = "github:clairesrc/vibes-flake";

  outputs = { self, nixpkgs, vibes-flake, ... }: {
    nixosConfigurations.your-host = nixpkgs.lib.nixosSystem {
      modules = [
        vibes-flake.nixosModules.default
        {
          services.vibes = {
            enable = true;
            defaultAgent = "pi";
            port = 8080;
          };
        }
      ];
    };
  };
}
```

## Configuration

See [Vibes Configuration Docs](https://github.com/rcarmo/vibes/blob/main/docs/CONFIGURATION.md) for available environment variables.

For Pi agent integration, ensure the `pi` executable is available in PATH.
