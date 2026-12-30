build PKG:
    rom build '.#{{ PKG }}'

# nix build --print-out-paths pipes push only the runtime closure; this pushes
# the full build closure so the package builds without downloading build deps.
push PKG cache="michaeladler":
    nix-store -qR --include-outputs $(nix-store -qd $(nix build --print-out-paths -L '.#{{ PKG }}')) | grep -v '\.drv$' | cachix push {{ cache }}

build-all:
    #!/usr/bin/env bash
    set -euo pipefail
    mapfile -t pkgs < pkgs.txt
    for pkg in "${pkgs[@]}"; do
        if [[ "${GITHUB_ACTIONS:-}" == "true" ]]; then
            echo "::group::Building $pkg"
        else
            printf '\n==> Building %s\n' "$pkg"
        fi

        if nix build --show-trace -L ".#$pkg"; then
            if [[ "${GITHUB_ACTIONS:-}" == "true" ]]; then
                echo "::endgroup::"
            fi
        else
            status=$?
            if [[ "${GITHUB_ACTIONS:-}" == "true" ]]; then
                echo "::endgroup::"
            fi
            printf 'FAILED: %s (exit %d)\n' "$pkg" "$status" >&2
            exit "$status"
        fi
    done

packagelist:
    #!/bin/sh
    exec nix eval --json --impure --expr 'let flake = builtins.getFlake (toString ./.); in builtins.attrNames flake.packages.x86_64-linux' |
        jq -r 'sort | unique | .[]' |
        tee pkgs.txt

# Update a single package
update FNAME:
    #!/usr/bin/env bash
    set -euxo pipefail
    pkg=$(basename "$(dirname "{{ FNAME }}")")
    backup=$(mktemp)
    cp "{{ FNAME }}" "$backup"
    trap 'cp "$backup" "{{ FNAME }}"' ERR
    trap 'rm -f "$backup"' EXIT
    echo "{{ FNAME }}: starting update"
    nix-instantiate --show-trace --expr \
        "let flake = builtins.getFlake (toString ./.); in flake.packages.\${builtins.currentSystem}.\"$pkg\"" \
        --impure >/dev/null
    # Archive first so updater tools can resolve the local flake source.
    nix develop --command nix flake archive >/dev/null
    update_script=$(nix eval --json --impure --expr \
        "let flake = builtins.getFlake (toString ./.); in flake.packages.\${builtins.currentSystem}.\"$pkg\".updateScript or null" 2>/dev/null)
    mapfile -t update_cmd < <(jq -r '
        if type == "array" then .[]
        elif type == "object" and (.command | type == "array") then
            ["nix-update", "--flake", "--use-update-script"][]
        else empty end
    ' <<<"$update_script")
    if ((${#update_cmd[@]})); then
        if [[ "${update_cmd[0]##*/}" == unstable-update-script ]]; then
            # Nixpkgs' updater is not a nix-update CLI wrapper.
            update_script_drv=$(nix eval --raw --impure --expr \
                "let flake = builtins.getFlake (toString ./.); script = flake.packages.\${builtins.currentSystem}.\"$pkg\".updateScript; in builtins.head (builtins.attrNames (builtins.getContext (builtins.head script)))")
            nix build --no-link "$update_script_drv^out" >/dev/null
            nix develop --command env "UPDATE_NIX_ATTR_PATH=$pkg" "${update_cmd[@]}"
            nix build --show-trace -L --no-link ".#$pkg"
            git add -- "{{ FNAME }}"
            if ! git diff --cached --quiet -- "{{ FNAME }}"; then
                git commit -m "$pkg: update"
            fi
        else
            nix develop --command "${update_cmd[0]}" --commit --build "${update_cmd[@]:1}" "$pkg"
        fi
    else
        nix develop --command nix-update --commit --build --flake --version=branch "$pkg"
    fi
    echo "{{ FNAME }}: done"

update-all:
    #!/usr/bin/env bash
    set -euo pipefail
    echo "Updating nix flakes..."
    nix flake update
    echo "Updating packages..."
    mapfile -d '' -t files < <(find pkgs -type f -name "*.nix" -print0 | sort -z)
    failed=()
    for file in "${files[@]}"; do
        if [[ "${GITHUB_ACTIONS:-}" == "true" ]]; then
            echo "::group::Updating $file"
        else
            printf '\n==> Updating %s\n' "$file"
        fi

        if just update "$file"; then
            if [[ "${GITHUB_ACTIONS:-}" == "true" ]]; then
                echo "::endgroup::"
            fi
        else
            status=$?
            if [[ "${GITHUB_ACTIONS:-}" == "true" ]]; then
                echo "::endgroup::"
            fi
            printf 'FAILED: %s (exit %d)\n' "$file" "$status" >&2
            failed+=("$file")
        fi
    done
    if ((${#failed[@]})); then
        printf '\nFAILED packages (%d):\n' "${#failed[@]}" >&2
        printf '  %s\n' "${failed[@]}" >&2
        echo "Done with failures."
    else
        echo "Success!"
    fi
