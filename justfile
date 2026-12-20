default: nix

home:
    home-manager switch --flake . -b backup

# Run inside Rex with client Remote Control enabled.
[macos]
rex-font:
    rex do client.setting.terminal.typography.font 'value=Monaspace Neon NF'
    rex do client.setting.terminal.typography.style value=Medium
    rex do client.setting.terminal.typography.size value=14
    rex do client.setting.terminal.advanced_fonts.ligatures value=true

sketchybar: nix
    sketchybar --reload

[macos]
restart-aerospace:
    launchctl kickstart -k "gui/$(id -u)/org.nixos.aerospace"

[linux]
nix:
    nixos-rebuild switch --sudo --flake .# --impure

[macos]
nix:
    sudo nix run nix-darwin -- switch --flake .#

[linux]
nix-reboot:
    nixos-rebuild boot --sudo --flake .# --impure

format:
    treefmt

fix:
    statix fix .
    deadnix --edit .
    treefmt

fmt-check:
    treefmt --ci

lint:
    statix check .
    deadnix --fail .
    uv run --locked ruff check scripts tests

typecheck:
    uv run --locked ty check scripts tests

test:
    uv run --locked pytest

eval-check:
    nix eval --no-write-lock-file --json '.#darwinConfigurations' \
        --apply 'configs: builtins.mapAttrs (_: c: c.system.drvPath) configs'
    nix eval --no-write-lock-file --json '.#nixosConfigurations' \
        --apply 'configs: builtins.mapAttrs (_: c: c.config.system.build.toplevel.drvPath) (builtins.removeAttrs configs ["grouse"])'
    nix eval --no-write-lock-file --json '.#homeConfigurations' \
        --apply 'configs: builtins.mapAttrs (_: c: c.activationPackage.drvPath) configs'

eval-check-grouse:
    nix eval --no-write-lock-file --impure '.#nixosConfigurations.grouse.config.system.build.toplevel.drvPath'

check: lint fmt-check typecheck test eval-check
