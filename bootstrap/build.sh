#!/bin/sh
# Builds the Primer compiler, ./primerc, from its source in compiler/, using a release of Primer that it
# downloads, as Go and Rust do.
#
#     sh bootstrap/build.sh                         builds ./primerc
#
# The compiler is written in Primer, so something must make it the first time: the release named in
# bootstrap/stage0.txt, downloaded once into bootstrap/stage0/ and checked against the SHA-256 written
# there. On Linux and macOS, on ARM64 and on x86-64, with no C:
#
#     1. the release makes the compiler in compiler/ with the native backend, with the kernel and the
#        platform it came with (its compiler/kernel.primer and compiler/macos.primer or linux.primer),
#        which its code expects
#     2. that compiler makes the compiler again, with the kernel and the platform in compiler/: this is
#        ./primerc
#
# So the compiler's own source may use only what the release in bootstrap/stage0.txt understands. A
# change that teaches the compiler something new is released before the compiler itself uses it.
#
# PRIMER_STAGE0 gives a Primer to build with in place of the release: a folder that has primerc and
# compiler/, as a release's `primer` folder has, such as ~/.primer/current. It is for a compiler that is
# not released yet.
#
# The release is downloaded from GitHub with curl or wget. PRIMER_RELEASES gives another place to download
# releases from: a mirror, or a folder for trying a release that was made here (a file:// address).
set -e
here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/primer-build.XXXXXX")
trap 'rm -rf "$work"' EXIT

sha256_of() {
    if command -v sha256sum > /dev/null 2>&1; then
        sha256sum "$1" | cut -d ' ' -f 1
    else
        shasum -a 256 "$1" | cut -d ' ' -f 1
    fi
}

platform() {
    case "$(uname -s)-$(uname -m)" in
        Linux-x86_64 | Linux-amd64) echo linux-x86_64 ;;
        Linux-aarch64 | Linux-arm64) echo linux-arm64 ;;
        Darwin-arm64) echo macos-arm64 ;;
        Darwin-x86_64) echo macos-x86_64 ;;
        *) echo "" ;;
    esac
}

if [ -n "$PRIMER_STAGE0" ]; then
    stage0=$(cd "$PRIMER_STAGE0" && pwd)
    if [ ! -x "$stage0/primerc" ]; then
        echo "PRIMER_STAGE0 is $PRIMER_STAGE0, which has no primerc: give the folder of a release, such as ~/.primer/current." >&2
        exit 1
    fi
else
    version=$(sed -n 's/^version //p' "$here/bootstrap/stage0.txt")
    if [ -z "$version" ] || [ "$version" = none ]; then
        echo "bootstrap/stage0.txt names no release to build Primer with. Give one with PRIMER_STAGE0, the folder of a Primer that is built (such as ~/.primer/current)." >&2
        exit 1
    fi
    name=$(platform)
    if [ -z "$name" ]; then
        echo "Primer makes programs for Linux and macOS, on x86-64 and on ARM64, and $(uname -s) on $(uname -m) is none of those." >&2
        exit 1
    fi
    expected=$(awk -v p="$name" '$1 == p { print $2 }' "$here/bootstrap/stage0.txt")
    stage0="$here/bootstrap/stage0/$version/primer"
    if [ ! -x "$stage0/primerc" ]; then
        if [ -z "$expected" ]; then
            echo "bootstrap/stage0.txt gives no SHA-256 for the release $version on $name." >&2
            exit 1
        fi
        address="${PRIMER_RELEASES:-https://github.com/nuandy/primerlang/releases/download}/v$version/primer-$name.tar.gz"
        echo "Downloading Primer $version to build Primer with, once: $address" >&2
        if command -v curl > /dev/null 2>&1 && curl -fsSL -o "$work/release.tar.gz" "$address"; then
            :
        elif ! command -v curl > /dev/null 2>&1 && command -v wget > /dev/null 2>&1 && wget -q -O "$work/release.tar.gz" "$address"; then
            :
        else
            echo "Primer $version could not be downloaded from $address, with curl or wget. Give a folder of releases with PRIMER_RELEASES, or a Primer that is built with PRIMER_STAGE0." >&2
            exit 1
        fi
        found=$(sha256_of "$work/release.tar.gz")
        if [ "$found" != "$expected" ]; then
            echo "The release downloaded from $address has the SHA-256 $found, and bootstrap/stage0.txt says $expected. It was not used." >&2
            exit 1
        fi
        rm -rf "$here/bootstrap/stage0/$version.new"
        mkdir -p "$here/bootstrap/stage0/$version.new"
        tar -xzf "$work/release.tar.gz" -C "$here/bootstrap/stage0/$version.new"
        rm -rf "$here/bootstrap/stage0/$version"
        mv "$here/bootstrap/stage0/$version.new" "$here/bootstrap/stage0/$version"
    fi
fi
# The machine the native backend makes programs for
case "$(uname -s)-$(uname -m)" in
    Darwin-arm64) target=macos-arm64 ;;
    Linux-aarch64 | Linux-arm64) target=linux-arm64 ;;
    Darwin-x86_64) target=macos-x86_64 ;;
    Linux-x86_64 | Linux-amd64) target=linux-x86_64 ;;
    *)
        echo "Primer makes programs for Linux and macOS, on x86-64 and on ARM64, and $(uname -s) on $(uname -m) is none of those." >&2
        exit 1
        ;;
esac
system=${target%-*}
if [ ! -f "$stage0/compiler/kernel.primer" ] || [ ! -f "$stage0/compiler/$system.primer" ]; then
    echo "The Primer to build with, $stage0, has no native backend for $system: build with a release of Primer, v0.1 or later." >&2
    exit 1
fi

# The Primer to build with makes the compiler natively, with its own kernel and platform and the library
# here (a folder of its own, `home`, has them), and that compiler makes it again with those here. No C
# compiler is given to either, so neither can use one. Nothing kept in cache/ is used: what is kept there
# was made by another compiler.
mkdir -p "$work/home" "$work/made" "$work/made_first"
ln -s "$stage0/compiler" "$work/home/compiler"
ln -s "$here/library" "$work/home/library"
if ! PRIMER_HOST=$target PRIMER_RUNTIME_CACHE=0 "$stage0/primerc" command "$work/home" "$work/made" "" build "$here/compiler/primerc.primer" --target "$target" -o "$work/made_first/primerc" > "$work/said" 2>&1 \
    || ! PRIMER_HOST=$target PRIMER_RUNTIME_CACHE=0 "$work/made_first/primerc" command "$here" "$work/made" "" build "$here/compiler/primerc.primer" --target "$target" -o "$work/primerc" >> "$work/said" 2>&1; then
    echo "The compiler could not be made by the Primer it is built with:" >&2
    cat "$work/said" >&2
    exit 1
fi
cp "$work/primerc" "$here/primerc.tmp.$$"
chmod 755 "$here/primerc.tmp.$$"
mv -f "$here/primerc.tmp.$$" "$here/primerc"      # same-filesystem atomic rename
# what names this compiler, for the cache of what it made before (compiler/command.primer, `runtime_of`):
# itself, which is the same each time it is made from the same source
sha256_of "$here/primerc" > "$here/primerc.id.tmp.$$"
mv -f "$here/primerc.id.tmp.$$" "$here/primerc.id"
echo "Built $here/primerc"

