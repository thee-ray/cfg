set positional-arguments

prelude := '''
set -euo pipefail
repo=''' + quote(justfile_directory()) + "\n" + '''
links="$repo/links"

die() { echo "error: $*" >&2; exit 1; }

# Succeed if `links` has an entry named $1.
has_entry() { awk -v n="$1" '$1 == n { found=1 } END { exit !found }' "$links"; }

# Fail unless path $1 is free of `..` components.
check_path() {
    if [[ "$1" =~ (^|/)\.\.(/|$) ]]; then
        echo "error: path '$1' must not contain '..'" >&2; return 1
    fi
}

# Set src and dst for entry $1 with home path $2.
resolve() {
    check_path "$2" || return 1
    src="$repo/configs/$1"
    dst="${2/#\~\//$HOME/}"
}

# Look up entry $1 in `links` and resolve it; exit if it is missing.
lookup() {
    local target
    target="$(awk -v n="$1" '$1 == n { print $2; exit }' "$links")"
    [[ -n "$target" ]] || die "no entry '$1' in links"
    resolve "$1" "$target" || exit 1
}

is_linked() { [[ -L "$dst" && "$(readlink "$dst")" == "$src" ]]; }

make_link() {
    mkdir -p "$(dirname "$dst")"
    ln -s "$src" "$dst"
}

replace_link() {
    rm -rf "$dst"
    make_link
    echo "replaced: $dst -> $src"
}
'''

# List available recipes.
default:
    @just --justfile "{{ justfile() }}" --list

# Link entries; if a target already exists, ask whether to skip or replace it.
link name="":
    #!/usr/bin/env bash
    {{ prelude }}
    name="$1"
    found=0
    status=0

    while read -r entry target _ <&3; do
        [[ -z "$entry" || "$entry" == \#* ]] && continue
        [[ -n "$name" && "$entry" != "$name" ]] && continue
        found=1

        resolve "$entry" "$target" || { status=1; continue; }

        if [[ ! -e "$src" ]]; then
            echo "error: $src does not exist" >&2; status=1; continue
        fi
        if is_linked; then
            echo "already linked: $dst -> $src"; continue
        fi
        if [[ -e "$dst" || -L "$dst" ]]; then
            while true; do
                read -rp "$dst already exists. [s]kip or [r]eplace? " answer
                case "$answer" in
                    s|S) echo "skipped: $dst"; continue 2 ;;
                    r|R) replace_link; continue 2 ;;
                esac
            done
        fi

        make_link
        echo "linked: $dst -> $src"
    done 3< "$links"

    [[ $found == 1 ]] || die "no entry '$name' in links"
    exit $status

# Remove whatever is at the entry's target in home, then link it.
link-replace name:
    #!/usr/bin/env bash
    {{ prelude }}
    lookup "$1"
    [[ -e "$src" ]] || die "$src does not exist"
    replace_link

# Add an entry to `links`.
add name path:
    #!/usr/bin/env bash
    {{ prelude }}
    name="$1"
    path="$2"

    [[ ! "$name" =~ [[:space:]] ]] || die "name '$name' must not contain whitespace"
    check_path "$path" || exit 1
    ! has_entry "$name" || die "entry '$name' already exists in links"

    # Store paths under home as ~/... so `links` stays portable.
    [[ "$path" == "$HOME"/* ]] && path="~${path#"$HOME"}"
    printf '%-19s %s\n' "$name" "$path" >> "$links"

# Copy an entry's config from home into configs/, then replace the home copy with a link.
pull name:
    #!/usr/bin/env bash
    {{ prelude }}
    lookup "$1"

    if is_linked; then
        echo "already linked: $dst -> $src"; exit 0
    fi
    [[ -e "$dst" ]] || die "$dst does not exist"

    rm -rf "$src"
    mkdir -p "$repo/configs"
    cp -R "$dst" "$src"
    echo "copied: $dst -> $src"
    replace_link
