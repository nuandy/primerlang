#!/bin/sh
# Runs the tests of Primer: the cases in tests/cases, tried by tests/run.primer.
#
#     sh tests/run.sh                      every case
#     sh tests/run.sh generics tasks       only tests/cases/generics.cases and tasks.cases
#     sh tests/run.sh --check-memory       every program is made with the memory checker (`primer run
#                                          --check-memory`), which stops one that uses memory after it was
#                                          given back or past a block's end, or ends with some never given back
#     sh tests/run.sh --part 2/4           the second of four parts of the groups, each taking about as long
#                                          as the others (by tests/times.txt, how long each group took with
#                                          the memory checker; by its cases for one that is not there), for
#                                          machines that run the parts at the same time
#
# The runner is a Primer program. It is built first, so that it tries several cases at the same time.
here=$(cd "$(dirname "$0")/.." && pwd)
tmp=${TMPDIR:-/tmp}
tmp=${tmp%/}                    # macOS's ends with `/`, and the folders of the cases are compared as text
work=$(mktemp -d "$tmp/primer-tests.XXXXXX") || exit 1
trap 'exit 130' INT
trap 'exit 143' TERM
mkdir "$work/cases" "$work/peers"
# The runner is built for this machine, whatever PRIMER_HOST says the cases are made for: on a Mac with
# Apple's processors, Rosetta stops a program for x86-64 whose threads start programs at the same time.
if ! env -u PRIMER_HOST "$here/primer" build "$here/tests/run.primer" -o "$work/run" > /dev/null; then
    rm -rf "$work"
    exit 1
fi
while [ "$1" = "--check-memory" ] || [ "$1" = "--part" ]; do
    if [ "$1" = "--check-memory" ]; then
        shift
        PRIMER_CHECK_MEMORY=1
        export PRIMER_CHECK_MEMORY
    else
        part=${2%/*}
        parts=${2#*/}
        shift 2
        # each group, the longest first, to the part that takes least so far: a group that tests/times.txt
        # does not have takes as long as its cases would at the rate of those it has
        groups=$(for file in "$here"/tests/cases/*.cases; do
            printf '%s %s\n' "$(grep -c '^=== ' "$file")" "$(basename "$file" .cases)"
        done | awk -v times="$here/tests/times.txt" '
            BEGIN { while ((getline line < times) > 0) if (line !~ /^#/) { split(line, field, " "); taken[field[2]] = field[1] } }
            { cases[$2] = $1; names[++count] = $2 }
            END {
                for (i = 1; i <= count; i++) if (names[i] in taken) { seconds += taken[names[i]]; known += cases[names[i]] }
                rate = known > 0 ? seconds / known : 1
                for (i = 1; i <= count; i++) {
                    name = names[i]
                    printf "%.1f %s\n", (name in taken) ? taken[name] : cases[name] * rate, name
                }
            }' | sort -k1,1nr -k2,2 | awk -v part="$part" -v parts="$parts" '{
            best = 1
            for (i = 2; i <= parts; i++) if (load[i] < load[best]) best = i
            load[best] += $1
            if (best == part) printf "%s ", $2
        }')
        set -- $groups "$@"
    fi
done
"$work/run" "$here" "$work" "$@"
status=$?
if [ "$status" -eq 0 ]; then
    chmod -R u+rwx "$work" 2> /dev/null     # some cases leave a folder that may not be read
    rm -rf "$work"                  # the folders of the cases that failed are kept, to be looked at
fi
exit "$status"
