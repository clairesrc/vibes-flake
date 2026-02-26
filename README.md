# vibes-flake

Nix flake for [Vibes](https://github.com/rcarmo/vibes) - A mobile-focused chat app for coding agents via the ACP protocol, tuned for the Pi coding agent and Oh-My-Pi.

## Usage

### Run directly

```bash
# Run vibes with default settings (base pi agent)
nix run github:clairesrc/vibes-flake

# Run vibes-pi (preconfigured for base Pi agent mode)
nix run github:clairesrc/vibes-flake#vibes-pi

# Run vibes-omp (preconfigured for Oh-My-Pi agent mode)
nix run github:clairesrc/vibes-flake#vibes-omp
```

### Install to profile

```bash
nix profile install github:clairesrc/vibes-flake
```

### Development shell

```bash
nix develop github:clairesrc/vibes-flake
```

Includes both vibes and oh-my-pi (omp) for development.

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
            defaultAgent = "omp";  # or "pi" for base pi agent
            useOmp = true;         # use oh-my-pi instead of base pi
            port = 8080;
          };
        }
      ];
    };
  };
}
```

## Available Packages

| Package | Description |
|---------|-------------|
| `vibes` | Base vibes package |
| `vibes-pi` | Vibes preconfigured for base Pi agent |
| `vibes-omp` | Vibes preconfigured for Oh-My-Pi agent |

## Configuration

See [Vibes Configuration Docs](https://github.com/rcarmo/vibes/blob/main/docs/CONFIGURATION.md) for available environment variables.

### Agent Mode

- **`pi`**: Base Pi agent (requires `pi` executable in PATH)
- **`omp`**: Oh-My-Pi agent (uses omp-flake package)

The `vibes-omp` wrapper automatically sets `VIBES_PI_AGENT` to use the omp binary with the bundled `pi-vibes-tools.ts` extension.

## Dependencies

- [vibes](https://github.com/rcarmo/vibes) - The main application
- [oh-my-pi](https://github.com/can1357/oh-my-pi) - AI coding agent (via [omp-flake](https://github.com/clairesrc/omp-flake))
