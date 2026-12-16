#!/bin/bash
# Scratch check for QubesOS/qubes-core-agent-linux#716 (not committed): run the size capture of
# qvm-copy-to-vm.gnome as written on main and on the posted head ea469216, with the checker built
# from each tree, then the progress bar's arithmetic on the captured value under the script's
# own options (set -e -o pipefail).
# usage (inside the CI image): size-check.sh
set -u
f=$(mktemp -d); printf data > "$f/plain"
for tree in main posted; do
    make -s -C /s/$tree/qubes-rpc qubes-fs-tree-check >/dev/null 2>&1 || { echo "$tree: build failed"; continue; }
    chk=/s/$tree/qubes-rpc/qubes-fs-tree-check
    # the capture line of each tree's script
    line=$(grep -A1 -E '^if (size|output)=' /s/$tree/qubes-rpc/qvm-copy-to-vm.gnome | tr -s ' ' | tr -d '\\\n')
    echo "== $tree: $line"
    for warn in "" /nonexistent-lib.so; do
        if [[ $tree == main ]]; then
            size=$(LD_PRELOAD=$warn $chk --allow-symlinks --allow-directories --machine -- "$f/plain" 2>/dev/null)
        else
            size=$(LD_PRELOAD=$warn $chk --allow-symlinks --allow-directories --machine -- "$f/plain" 2>&1)
        fi
        echo "LD_PRELOAD=${warn:-(unset)}: exit $?, captured size: $(printf '%q' "$size")"
        ( set +u -e -o pipefail; pos=0; echo "progress value: $((100 * pos / size))" ) 2>&1 | sed 's/^/  /'
    done
done
rm -rf "$f"
