{
  description = "Vibes - A mobile-focused chat app for coding agents via ACP protocol, tuned for Pi and Oh-My-Pi";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    vibes-src = {
      url = "github:rcarmo/vibes";
      flake = false;
    };
    omp-flake = {
      url = "github:clairesrc/omp-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      vibes-src,
      omp-flake,
    }:
    let
      supportedSystems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;
      pkgsFor =
        system:
        import nixpkgs {
          inherit system;
          config.allowUnfree = true;
        };

      mkVibesPackage =
        pkgs:
        let
          py = pkgs.python312;
        in
        py.pkgs.buildPythonPackage {
          pname = "vibes";
          version = "0.1.81";
          src = vibes-src;
          pyproject = true;

          build-system = with py.pkgs; [
            setuptools
            wheel
          ];

          dependencies = with py.pkgs; [
            aiohttp
            aiosqlite
            pillow
            python-dotenv
          ];

          doCheck = false;

          meta = with pkgs.lib; {
            description = "Twitter-like SPA for interacting with coding agents via ACP protocol";
            homepage = "https://github.com/rcarmo/vibes";
            license = licenses.mit;
            maintainers = [ ];
            mainProgram = "vibes";
          };
        };

      mkVibesPi =
        pkgs:
        let
          vibesPkg = mkVibesPackage pkgs;
        in
        pkgs.writeShellApplication {
          name = "vibes-pi";
          runtimeInputs = [
            vibesPkg
            pkgs.python312
          ];
          text = ''
            export VIBES_DEFAULT_AGENT=''${VIBES_DEFAULT_AGENT:-pi}
            export VIBES_PI_ENABLED=''${VIBES_PI_ENABLED:-true}
            export VIBES_HOST=''${VIBES_HOST:-0.0.0.0}
            export VIBES_PORT=''${VIBES_PORT:-8080}
            exec ${vibesPkg}/bin/vibes "$@"
          '';
        };

      mkVibesOmp =
        pkgs: ompPkg:
        let
          vibesPkg = mkVibesPackage pkgs;
          piExtension = "${vibesPkg}/${pkgs.python312.sitePackages}/vibes/extensions/pi-vibes-tools.ts";
        in
        pkgs.writeShellApplication {
          name = "vibes-omp";
          runtimeInputs = [
            vibesPkg
            ompPkg
            pkgs.python312
          ];
          text = ''
            export VIBES_DEFAULT_AGENT=''${VIBES_DEFAULT_AGENT:-pi}
            export VIBES_PI_ENABLED=''${VIBES_PI_ENABLED:-true}
            export VIBES_HOST=''${VIBES_HOST:-0.0.0.0}
            export VIBES_PORT=''${VIBES_PORT:-8080}
            export VIBES_PI_AGENT=''${VIBES_PI_AGENT:-${ompPkg}/bin/omp --mode rpc --no-session -e ${piExtension}}
            exec ${vibesPkg}/bin/vibes "$@"
          '';
        };

    in
    {
      packages = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
          vibesPkg = mkVibesPackage pkgs;
          ompPkg = omp-flake.packages.${system}.default;
        in
        {
          default = vibesPkg;
          vibes = vibesPkg;
          vibes-pi = mkVibesPi pkgs;
          vibes-omp = mkVibesOmp pkgs ompPkg;
        }
      );

      apps = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
          vibesPkg = mkVibesPackage pkgs;
          ompPkg = omp-flake.packages.${system}.default;
        in
        {
          default = {
            type = "app";
            program = "${vibesPkg}/bin/vibes";
          };
          vibes = {
            type = "app";
            program = "${vibesPkg}/bin/vibes";
          };
          vibes-pi = {
            type = "app";
            program = "${mkVibesPi pkgs}/bin/vibes-pi";
          };
          vibes-omp = {
            type = "app";
            program = "${mkVibesOmp pkgs ompPkg}/bin/vibes-omp";
          };
        }
      );

      devShells = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
          ompPkg = omp-flake.packages.${system}.default;
          vibesPkg = mkVibesPackage pkgs;
          piExtension = "${vibesPkg}/${pkgs.python312.sitePackages}/vibes/extensions/pi-vibes-tools.ts";
        in
        {
          default = pkgs.mkShell {
            packages = with pkgs; [
              python312
              python312Packages.pip
              python312Packages.setuptools
              python312Packages.wheel
              python312Packages.aiohttp
              python312Packages.aiosqlite
              python312Packages.pillow
              python312Packages.python-dotenv
              python312Packages.pytest
              python312Packages.pytest-asyncio
              python312Packages.pytest-aiohttp
              ompPkg
            ];

            shellHook = ''
              export VIBES_DEFAULT_AGENT=''${VIBES_DEFAULT_AGENT:-pi}
              export VIBES_PI_ENABLED=''${VIBES_PI_ENABLED:-true}
              export VIBES_HOST=''${VIBES_HOST:-127.0.0.1}
              export VIBES_PORT=''${VIBES_PORT:-8080}
              export VIBES_DEBUG=''${VIBES_DEBUG:-false}
              export VIBES_DB_PATH=''${VIBES_DB_PATH:-./vibes.db}
              export VIBES_PI_AGENT=''${VIBES_PI_AGENT:-${ompPkg}/bin/omp --mode rpc --no-session -e ${piExtension}}
              echo "Vibes development environment"
              echo "Run 'vibes' to start the server"
              echo "Configured for Oh-My-Pi (omp) agent mode"
            '';
          };
        }
      );

      overlays.default = final: prev: {
        vibes = mkVibesPackage final;
      };

      nixosModules.default =
        {
          config,
          lib,
          pkgs,
          ...
        }:
        let
          cfg = config.services.vibes;
          ompPkg = omp-flake.packages.${pkgs.system}.default;
          vibesPkg = mkVibesPackage pkgs;
          piExtension = "${vibesPkg}/${pkgs.python312.sitePackages}/vibes/extensions/pi-vibes-tools.ts";
        in
        {
          options.services.vibes = {
            enable = lib.mkEnableOption "Vibes chat server for coding agents";

            package = lib.mkOption {
              type = lib.types.package;
              default = vibesPkg;
              description = "The vibes package to use";
            };

            host = lib.mkOption {
              type = lib.types.str;
              default = "0.0.0.0";
              description = "Host address to bind to";
            };

            port = lib.mkOption {
              type = lib.types.port;
              default = 8080;
              description = "Port to listen on";
            };

            defaultAgent = lib.mkOption {
              type = lib.types.enum [
                "acp"
                "pi"
                "omp"
              ];
              default = "omp";
              description = "Default agent mode (acp, pi, or omp for oh-my-pi)";
            };

            piEnabled = lib.mkOption {
              type = lib.types.bool;
              default = true;
              description = "Enable Pi RPC agent";
            };

            useOmp = lib.mkOption {
              type = lib.types.bool;
              default = true;
              description = "Use oh-my-pi (omp) instead of base pi agent";
            };

            ompPackage = lib.mkOption {
              type = lib.types.package;
              default = ompPkg;
              description = "The oh-my-pi package to use";
            };

            debug = lib.mkOption {
              type = lib.types.bool;
              default = false;
              description = "Enable debug mode";
            };

            dataDir = lib.mkOption {
              type = lib.types.path;
              default = "/var/lib/vibes";
              description = "Directory for database and config";
            };

            user = lib.mkOption {
              type = lib.types.str;
              default = "vibes";
              description = "User to run vibes as";
            };

            group = lib.mkOption {
              type = lib.types.str;
              default = "vibes";
              description = "Group to run vibes as";
            };
          };

          config = lib.mkIf cfg.enable {
            users.users.${cfg.user} = {
              isSystemUser = true;
              group = cfg.group;
              home = cfg.dataDir;
            };

            users.groups.${cfg.group} = { };

            systemd.services.vibes = {
              description = "Vibes chat server for coding agents";
              wantedBy = [ "multi-user.target" ];
              after = [ "network.target" ];

              environment = {
                VIBES_HOST = cfg.host;
                VIBES_PORT = toString cfg.port;
                VIBES_DEFAULT_AGENT = cfg.defaultAgent;
                VIBES_PI_ENABLED = if cfg.piEnabled then "true" else "false";
                VIBES_DEBUG = if cfg.debug then "true" else "false";
                VIBES_DB_PATH = "${cfg.dataDir}/vibes.db";
              }
              // lib.optionalAttrs cfg.useOmp {
                VIBES_PI_AGENT = "${cfg.ompPackage}/bin/omp --mode rpc --no-session -e ${piExtension}";
              };

              serviceConfig = {
                Type = "simple";
                User = cfg.user;
                Group = cfg.group;
                WorkingDirectory = cfg.dataDir;
                ExecStart = "${cfg.package}/bin/vibes";
                Restart = "on-failure";
                RestartSec = "5s";

                StateDirectory = "vibes";
                StateDirectoryMode = "0750";

                ProtectSystem = "strict";
                ProtectHome = true;
                NoNewPrivileges = true;
                PrivateTmp = true;
              };
            };
          };
        };
    };
}
