# Symlink configs from this repo's configs/ directory into the home directory, as mapped in `links`.
# Usage: just link                    # link everything in `links`
#        just link ghostty            # link one entry
#        just link-replace ghostty    # remove whatever is at the target, then link
#        just add nvim ~/.config/nvim # add an entry to links
#        just pull nvim               # copy the home config into configs/, then link it

set positional-arguments

# List available recipes.
default:
    @just --justfile "{{ justfile() }}" --list

# Link entries; if a target already exists, ask whether to skip or replace it.
link name="":
    #!/usr/bin/env bash
    set -euo pipefail
    name="$1"
    repo="{{ justfile_directory() }}"
    found=0
    status=0

    while read -r entry target _ <&3; do
        [[ -z "$entry" || "$entry" == \#* ]] && continue
        [[ -n "$name" && "$entry" != "$name" ]] && continue
        found=1

        src="$repo/configs/$entry"
        dst="${target/#\~\//$HOME/}"

        if [[ ! -e "$src" ]]; then
            echo "error: $src does not exist" >&2; status=1; continue
        fi
        if [[ -L "$dst" && "$(readlink "$dst")" == "$src" ]]; then
            echo "already linked: $dst -> $src"; continue
        fi
        if [[ -e "$dst" || -L "$dst" ]]; then
            while true; do
                read -rp "$dst already exists. [s]kip or [r]eplace? " answer
                case "$answer" in
                    s|S) echo "skipped: $dst"; continue 2 ;;
                    r|R) just --justfile "{{ justfile() }}" link-replace "$entry" || status=1; continue 2 ;;
                esac
            done
        fi

        mkdir -p "$(dirname "$dst")"
        ln -s "$src" "$dst"
        echo "linked: $dst -> $src"
    done 3< "$repo/links"

    if [[ $found == 0 ]]; then
        echo "error: no entry '$name' in links" >&2; exit 1
    fi
    exit $status

# Remove whatever is at the entry's target in home, then link it.
link-replace name:
    #!/usr/bin/env bash
    set -euo pipefail
    name="$1"
    repo="{{ justfile_directory() }}"
    target="$(awk -v n="$name" '$1 == n { print $2; exit }' "$repo/links")"
    if [[ -z "$target" ]]; then
        echo "error: no entry '$name' in links" >&2; exit 1
    fi

    src="$repo/configs/$name"
    dst="${target/#\~\//$HOME/}"

    if [[ ! -e "$src" ]]; then
        echo "error: $src does not exist" >&2; exit 1
    fi

    rm -rf "$dst"
    mkdir -p "$(dirname "$dst")"
    ln -s "$src" "$dst"
    echo "replaced: $dst -> $src"

# Add an entry to `links`.
add name path:
    #!/usr/bin/env bash
    set -euo pipefail
    name="$1"
    path="$2"
    links="{{ justfile_directory() }}/links"

    if [[ "$name" =~ [[:space:]] ]]; then
        echo "error: name '$name' must not contain whitespace" >&2; exit 1
    fi
    if [[ "$path" =~ (^|/)\.\.(/|$) ]]; then
        echo "error: path '$path' must not contain '..'" >&2; exit 1
    fi
    if awk -v n="$name" '$1 == n { found=1 } END { exit !found }' "$links"; then
        echo "error: entry '$name' already exists in links" >&2; exit 1
    fi

    [[ "$path" == "$HOME"/* ]] && path="~${path#"$HOME"}"
    printf '%-19s %s\n' "$name" "$path" >> "$links"

# Copy an entry's config from home into configs/, then replace the home copy with a link.
pull name:
    #!/usr/bin/env bash
    set -euo pipefail
    name="$1"
    repo="{{ justfile_directory() }}"
    target="$(awk -v n="$name" '$1 == n { print $2; exit }' "$repo/links")"
    if [[ -z "$target" ]]; then
        echo "error: no entry '$name' in links" >&2; exit 1
    fi

    src="$repo/configs/$name"
    dst="${target/#\~\//$HOME/}"

    if [[ -L "$dst" && "$(readlink "$dst")" == "$src" ]]; then
        echo "already linked: $dst -> $src"; exit 0
    fi
    if [[ ! -e "$dst" ]]; then
        echo "error: $dst does not exist" >&2; exit 1
    fi

    rm -rf "$src"
    mkdir -p "$repo/configs"
    cp -R "$dst" "$src"
    echo "copied: $dst -> $src"
    just --justfile "{{ justfile() }}" link-replace "$name"
