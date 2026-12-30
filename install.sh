#!/bin/sh
# Installs Primer from its releases on GitHub, for Linux and macOS, on x86-64 and on ARM64:
#
#     curl -fsSL https://raw.githubusercontent.com/nuandy/primerlang/main/install.sh | sh
#
# It puts the release in ~/.primer/versions/VERSION, points ~/.primer/current at it, and writes the
# command ~/.primer/bin/primer. Running it again installs the newest release beside the others.
#
# If ~/.primer/bin is not in the PATH, it writes ~/.primer/env, which puts it there, and a line that
# reads that file at the end of the shell's startup files: ~/.profile, ~/.bashrc, ~/.bash_profile and
# ~/.bash_login where they are there, and ~/.zshenv where it is there or zsh is the shell. For fish it writes
# ~/.config/fish/conf.d/primer.fish. A file that has the line already is left as it is.
#
#     PRIMER_VERSION=0.1.0       a given version, not the newest
#     PRIMER_HOME=FOLDER         somewhere else than ~/.primer
#     PRIMER_NO_MODIFY_PATH=1    no change to the startup files: say what to add instead
#
# The archive is checked against the SHA256SUMS of the same release, which finds an archive that was cut
# short or damaged. That both come from GitHub over HTTPS is what says they are Primer's.
set -e

say() {
    echo "$@" >&2
}

case "$(uname -s)-$(uname -m)" in
    Linux-x86_64 | Linux-amd64) name=linux-x86_64 ;;
    Linux-aarch64 | Linux-arm64) name=linux-arm64 ;;
    Darwin-arm64) name=macos-arm64 ;;
    Darwin-x86_64) name=macos-x86_64 ;;
    *)
        say "There is no release of Primer for $(uname -s) on $(uname -m): there are releases for Linux and macOS, on x86-64 and on ARM64. Primer makes programs only for those: https://github.com/nuandy/primerlang"
        exit 1
        ;;
esac

releases=${PRIMER_RELEASES:-https://github.com/nuandy/primerlang/releases}
if [ -n "$PRIMER_VERSION" ]; then
    from="$releases/download/v$PRIMER_VERSION"
else
    from="$releases/latest/download"
fi
root=${PRIMER_HOME:-$HOME/.primer}
case "$root" in
    *[\"\'\`\$\\]* | *"
"*)
        say "PRIMER_HOME contains unsupported shell metacharacters: $root"
        exit 1
        ;;
esac

fetch() {   # fetch ADDRESS FILE
    if command -v curl > /dev/null 2>&1; then
        curl -fsSL -o "$2" "$1"
    elif command -v wget > /dev/null 2>&1; then
        wget -q -O "$2" "$1"
    else
        say "Installing Primer needs curl or wget to download it."
        exit 1
    fi
}

work=$(mktemp -d "${TMPDIR:-/tmp}/primer-install.XXXXXX")
trap 'rm -rf "$work"' EXIT

say "Downloading Primer for $name from $from"
fetch "$from/primer-$name.tar.gz" "$work/primer.tar.gz"
fetch "$from/SHA256SUMS" "$work/SHA256SUMS"
expected=$(awk -v f="primer-$name.tar.gz" '$2 == f { print $1 }' "$work/SHA256SUMS")
if command -v sha256sum > /dev/null 2>&1; then
    found=$(sha256sum "$work/primer.tar.gz" | cut -d ' ' -f 1)
else
    found=$(shasum -a 256 "$work/primer.tar.gz" | cut -d ' ' -f 1)
fi
if [ -z "$expected" ] || [ "$found" != "$expected" ]; then
    say "The archive downloaded has the SHA-256 $found, and the release's SHA256SUMS says ${expected:-nothing}. Nothing was installed."
    exit 1
fi

mkdir -p "$work/unpacked"
tar -xzf "$work/primer.tar.gz" -C "$work/unpacked"
version=$(cat "$work/unpacked/primer/VERSION")
case "$version" in
    "" | *[!0-9A-Za-z._-]* | *..*)
        say "The archive's VERSION file is invalid: $version. Nothing was installed."
        exit 1
        ;;
esac
mkdir -p "$root/versions" "$root/bin"
root=$(cd "$root" && pwd)
rm -rf "$root/versions/$version"
mv "$work/unpacked/primer" "$root/versions/$version"
ln -sfn "versions/$version" "$root/current"
cat > "$root/bin/primer" <<EOF
#!/bin/sh
exec "$root/current/primer" "\$@"
EOF
chmod 755 "$root/bin/primer"

say "Installed Primer $version in $root/versions/$version, and the command $root/bin/primer."
if ! command -v cc > /dev/null 2>&1 && ! command -v gcc > /dev/null 2>&1 && ! command -v clang > /dev/null 2>&1; then
    say "Primer makes programs itself, with no C compiler. A program that calls C needs one, and there is none yet."
fi

# The PATH. One line in each startup file reads $root/env, so that a later install changes only that file.
case ":$PATH:" in
    *":$root/bin:"*) exit 0 ;;
esac
if [ -n "$PRIMER_NO_MODIFY_PATH" ]; then
    say "Add $root/bin to your PATH to run \`primer\`, for example with this line in ~/.profile or ~/.zshenv:
    export PATH=\"$root/bin:\$PATH\""
    exit 0
fi
cat > "$root/env" <<EOF
# Puts Primer's command in the PATH. Written by Primer's install.sh, and read by a line in the shell's startup files.
case ":\$PATH:" in
    *":$root/bin:"*) ;;
    *) export PATH="$root/bin:\$PATH" ;;
esac
EOF
line=". \"$root/env\""
changed=
add_line() {   # add_line FILE
    if [ -f "$1" ] && grep -qxF "$line" "$1"; then
        return
    fi
    printf '\n# Primer\n%s\n' "$line" >> "$1"
    changed="$changed $1"
}
add_line "$HOME/.profile"
for file in "$HOME/.bashrc" "$HOME/.bash_profile" "$HOME/.bash_login"; do
    if [ -f "$file" ]; then
        add_line "$file"
    fi
done
zshenv="${ZDOTDIR:-$HOME}/.zshenv"
case "$SHELL" in
    */zsh) add_line "$zshenv" ;;
    *) if [ -f "$zshenv" ]; then add_line "$zshenv"; fi ;;
esac
if command -v fish > /dev/null 2>&1 || [ "${SHELL##*/}" = fish ]; then
    fish="${XDG_CONFIG_HOME:-$HOME/.config}/fish/conf.d/primer.fish"
    if [ ! -f "$fish" ]; then
        mkdir -p "$(dirname "$fish")"
        printf '# Puts Primer'"'"'s command in the PATH. Written by Primer'"'"'s install.sh.\nif not contains "%s" $PATH\n    set -gx PATH "%s" $PATH\nend\n' "$root/bin" "$root/bin" > "$fish"
        changed="$changed $fish"
    fi
fi
if [ -n "$changed" ]; then
    say "Added $root/bin to your PATH in:$changed"
fi
if [ "${SHELL##*/}" = fish ]; then
    say "To run \`primer\` in this shell now: set -gx PATH \"$root/bin\" \$PATH"
else
    say "To run \`primer\` in this shell now: . \"$root/env\""
fi
