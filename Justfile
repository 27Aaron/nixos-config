host := env("HOST", `hostname -s`)

# List all recipes
default:
    @just --list

# Format all Nix files
fmt:
    @nix fmt .

# Check formatting, deadnix, statix, and flake eval tests
check:
    @nix fmt . -- --check
    @deadnix --fail .
    @statix check .
    @nix flake check --no-build --all-systems

# Build host configuration to ./result and show package diff
build target=host:
    @nh os build path:. -H {{target}} --out-link result

# Build host configuration with nixos-rebuild (fallback)
build-native target=host:
    @nixos-rebuild build --flake path:.#{{target}}

# Build and activate host configuration
switch target=host:
    @nh os switch path:. -H {{target}}

# Build and activate host configuration with nixos-rebuild (fallback)
switch-native target=host:
    @sudo nixos-rebuild switch --flake path:.#{{target}}

# Build locally and deploy to a remote host as root (requires services'.openssh.rootLogin)
deploy target remote:
    @nh os switch path:. -H {{target}} --target-host {{remote}}

# Deploy to a remote host with nixos-rebuild (fallback; requires services'.openssh.rootLogin)
deploy-native target remote:
    @nixos-rebuild switch --flake path:.#{{target}} --target-host {{remote}}

# Update all flake inputs
update:
    @nix flake update

# Update a single flake input
update-input input:
    @nix flake update {{input}}

# Garbage-collect old generations and unreferenced store paths
gc:
    @nh clean all --keep 8 --keep-since 14d --ask
