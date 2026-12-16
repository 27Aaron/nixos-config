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

# Build and activate host configuration
switch target=host:
    @nh os switch path:. -H {{target}}

# Build locally and deploy to a remote host as root (requires services'.openssh.rootLogin)
deploy target remote:
    @nixos-rebuild switch --flake .#{{target}} --target-host {{remote}}

# Update all flake inputs
update:
    @nix flake update

# Update a single flake input
update-input input:
    @nix flake update {{input}}

# Garbage-collect old generations and unreferenced store paths
gc:
    @nh clean all --keep 8 --keep-since 14d --ask
