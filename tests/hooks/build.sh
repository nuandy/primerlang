#!/bin/sh
# Builds a program whose platform has hooks in it, for a case that must act at a moment inside the
# runtime: between the check of a path and its use, say, as someone else could.
#
#     sh $PRIMER/tests/hooks/build.sh $PRIMER HOOKS PROGRAM OUTPUT [OPTION...]
#
# An OPTION, such as `--check-memory`, is given to `primer build`.
#
# The compiler's folder is copied into ./hooked, and its platform for this machine (compiler/linux.primer
# or compiler/macos.primer) is changed as HOOKS says (insert.awk), with the functions of HOOKS and those of
# tests/hooks/SYSTEM.hooks added at its end. The program is then built with that copy. Nothing of it is
# in Primer itself: a program that is not built here has no hook.
#
# PRIMER_HOST, when it is set, is the machine the program is made for, as it is for `primer`.
set -e
primer=$1
hooks=$2
program=$3
output=$4
shift 4
target=$PRIMER_HOST
if [ -z "$target" ]; then
    case "$(uname -s)-$(uname -m)" in
        Darwin-arm64) target=macos-arm64 ;;
        Darwin-x86_64) target=macos-x86_64 ;;
        Linux-aarch64 | Linux-arm64) target=linux-arm64 ;;
        *) target=linux-x86_64 ;;
    esac
fi
system=${target%-*}
rm -rf hooked
mkdir -p hooked/home hooked/work
cp -R "$primer/compiler" hooked/home/compiler
ln -s "$primer/library" hooked/home/library
platform=hooked/home/compiler/$system.primer
awk -v platform="$system" -f "$primer/tests/hooks/insert.awk" "$hooks" "$primer/compiler/$system.primer" > "$platform"
cat "$primer/tests/hooks/$system.hooks" >> "$platform"
awk 'kept { print } /^@functions$/ { kept = 1 }' "$hooks" >> "$platform"
PRIMER_HOST=$target PRIMER_RUNTIME_CACHE=0 "$primer/primerc" command "$PWD/hooked/home" "$PWD/hooked/work" "" build "$@" "$program" --target "$target" -o "$output" > /dev/null
