#!/bin/sh
# Builds each benchmark in Primer, Rust, Go and Python, checks that they all print the same, and times
# them with hyperfine. benchmarks/README.md says what each one is and what the numbers mean.
#
#     sh benchmarks/run.sh              every benchmark
#     sh benchmarks/run.sh fib words    only these
#
# It needs hyperfine, cargo, go and python3 in the PATH. What it builds goes in benchmarks/out.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/.." && pwd)
out="$here/out"
mkdir -p "$out"
all="fib sieve trees words sha json_bench hello"
chosen=${*:-$all}

for tool in hyperfine cargo go python3; do
    command -v "$tool" >/dev/null || { echo "run.sh needs $tool in the PATH." >&2; exit 1; }
done

echo "Building..."
(cd "$here/rust" && cargo build --release --quiet && cargo build --profile checked --quiet)
for name in $chosen; do
    "$root/primer" build "$here/primer/$name.primer" -o "$out/$name-primer" >/dev/null
    go build -o "$out/$name-go" "$here/go/$name.go"
done

echo "Checking that every version prints the same..."
for name in $chosen; do
    want=$("$out/$name-primer")
    for other in "$here/rust/target/release/$name" "$here/rust/target/checked/$name" "$out/$name-go"; do
        got=$("$other")
        if [ "$got" != "$want" ]; then
            echo "$name: $other printed \"$got\", and Primer \"$want\"." >&2
            exit 1
        fi
    done
done
# Python's JSON has spaces after `,` and `:`, so its text is longer: only its sum is compared.
for name in $chosen; do
    want=$("$out/$name-primer")
    got=$(python3 "$here/python/$name.py")
    if [ "$name" = json_bench ]; then
        want=${want#* }
        got=${got#* }
    fi
    if [ "$got" != "$want" ]; then
        echo "$name: Python printed \"$got\", and Primer \"$want\"." >&2
        exit 1
    fi
done

echo "Timing..."
table="$out/results.md"
echo "| Benchmark | Primer | Rust | Rust, checked | Go | Python |" > "$table"
echo "|---|---|---|---|---|---|" >> "$table"
for name in $chosen; do
    runs=10
    python_runs=5
    case $name in
        hello) runs=50; python_runs=50 ;;
        sieve|trees|sha) python_runs=3 ;;
    esac
    hyperfine -N --warmup 1 --runs "$runs" --export-json "$out/$name.json" \
        -n primer "$out/$name-primer" \
        -n rust "$here/rust/target/release/$name" \
        -n rust-checked "$here/rust/target/checked/$name" \
        -n go "$out/$name-go" >/dev/null
    hyperfine -N --warmup 1 --runs "$python_runs" --export-json "$out/$name-python.json" \
        -n python "python3 $here/python/$name.py" >/dev/null
    python3 - "$out" "$name" >> "$table" <<'PY'
import json, sys
out, name = sys.argv[1], sys.argv[2]
times = {}
for path in (f"{out}/{name}.json", f"{out}/{name}-python.json"):
    for result in json.load(open(path))["results"]:
        times[result["name"]] = result["summary"]["time_wall_clock"]["median"] * 1000
cells = [f"{times[n]:,.1f} ms" for n in ("primer", "rust", "rust-checked", "go", "python")]
print(f"| {name} | " + " | ".join(cells) + " |")
PY
done
echo
cat "$table"
