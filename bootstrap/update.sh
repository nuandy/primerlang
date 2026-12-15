#!/bin/sh
# Checks a change to the compiler (compiler/*.primer), and builds ./primerc with it. Run this after any
# such change.
#
#     sh bootstrap/update.sh
#
# The compiler is written in Primer, so it is the compiler itself that makes the new source:
#
#     1. the release in bootstrap/stage0.txt makes the new compiler, and that compiler makes it again:
#        this is ./primerc (bootstrap/build.sh, which also takes PRIMER_STAGE0)
#     2. ./primerc makes itself once more, and that one makes itself again, with no C compiler, and the
#        two must be the same, to the byte
#
# So a change to the compiler may not use, in the compiler's own source, something that only the changed
# compiler understands. Teach the compiler first, release it, and then use it.
set -e
here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

sh "$here/bootstrap/build.sh"

case "$(uname -s)-$(uname -m)" in
    Darwin-arm64) target=macos-arm64 ;;
    Linux-aarch64 | Linux-arm64) target=linux-arm64 ;;
    Darwin-x86_64) target=macos-x86_64 ;;
    Linux-x86_64 | Linux-amd64) target=linux-x86_64 ;;
esac
mkdir -p "$work/a" "$work/b" "$work/aw" "$work/bw"
PRIMER_HOST=$target PRIMER_RUNTIME_CACHE=0 "$here/primerc" command "$here" "$work/aw" "" build "$here/compiler/primerc.primer" --target "$target" -o "$work/a/primerc" > /dev/null
PRIMER_HOST=$target PRIMER_RUNTIME_CACHE=0 "$work/a/primerc" command "$here" "$work/bw" "" build "$here/compiler/primerc.primer" --target "$target" -o "$work/b/primerc" > /dev/null
if ! cmp -s "$work/a/primerc" "$work/b/primerc"; then
    echo "The compiler made natively does not make itself the same twice."
    exit 1
fi
echo "The compiler made natively makes itself the same twice."
