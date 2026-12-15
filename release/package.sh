#!/bin/sh
# Makes the release of Primer for this machine: primer-PLATFORM.tar.gz, and its SHA-256 in
# primer-PLATFORM.tar.gz.sha256, in the folder given (the current one if none is).
#
#     sh release/package.sh [FOLDER]
#
# It holds one folder, `primer`, with what the `primer` command reads when it runs: the command, the
# compiler already built, compiler/ (the compiler's source, with the kernel and the platforms that every
# program is made with, and primer.h for C code that a program calls), library/, VERSION, the README and
# the licences, docs/ and the examples. Unpacked anywhere, `primer/primer` works with nothing else. A
# build of Primer from source starts from it (bootstrap/build.sh). .github/workflows/release.yml
# runs this on each platform.
set -e
here=$(cd "$(dirname "$0")/.." && pwd)
out=$(cd "${1:-.}" && pwd)
case "$(uname -s)-$(uname -m)" in
    Linux-x86_64 | Linux-amd64) name=linux-x86_64 ;;
    Linux-aarch64 | Linux-arm64) name=linux-arm64 ;;
    Darwin-arm64) name=macos-arm64 ;;
    Darwin-x86_64) name=macos-x86_64 ;;
    *)
        echo "Releases are made for Linux and macOS, on x86-64 and on ARM64, and this is $(uname -s) on $(uname -m)." >&2
        exit 1
        ;;
esac
sh "$here/bootstrap/build.sh" > /dev/null
work=$(mktemp -d "${TMPDIR:-/tmp}/primer-release.XXXXXX")
trap 'rm -rf "$work"' EXIT
mkdir "$work/primer"
cp "$here/primer" "$here/primerc" "$here/VERSION" "$here/README.md" "$here/LICENSE-MIT" "$here/LICENSE-APACHE" "$work/primer/"
cp -R "$here/compiler" "$here/library" "$here/examples" "$here/docs" "$work/primer/"
(cd "$work" && tar -czf "$out/primer-$name.tar.gz" primer)
if command -v sha256sum > /dev/null 2>&1; then
    sum=$(sha256sum "$out/primer-$name.tar.gz" | cut -d ' ' -f 1)
else
    sum=$(shasum -a 256 "$out/primer-$name.tar.gz" | cut -d ' ' -f 1)
fi
echo "$sum  primer-$name.tar.gz" > "$out/primer-$name.tar.gz.sha256"
echo "Made $out/primer-$name.tar.gz, Primer $(cat "$here/VERSION") for $name, SHA-256 $sum"
