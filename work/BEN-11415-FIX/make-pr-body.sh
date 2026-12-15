#!/bin/sh
# make-pr-body.sh <proof dir> <visible.md> <out.md>: the PR body from the visible text and the published transcripts.
set -e
P=${1:?proof dir}; VIS=${2:?visible text}; OUT=${3:?output}
fold() {
    printf '<details><summary>%s</summary>\n\n```\n' "$1"
    shift
    first=yes
    for f in "$@"; do
        [ "$first" = yes ] || printf '\n'
        first=no
        sed -e 's/\x1b\[[0-9;]*m//g' "$P/traces/$f"
    done
    printf '```\n\n</details>\n\n'
}
{
    cat "$VIS"
    printf '\n'
    fold "Before: R4.4 with the shipped package" r44/shipped-boot.txt r44/shipped-reinstall.txt
    fold "After: R4.4 with the fix" r44/fix-boot.txt r44/fix-reinstall.txt
    fold "Again: R4.4 after going back to the shipped package" r44/shipped-again-boot.txt
    fold "R4.4: seven /boot layouts with each package (the one without Xen fails with both, as on main)" r44/layouts-list.txt r44/shipped-layouts.txt r44/fix-layouts.txt r44/compare-shipped-fix.txt r44/shipped-again-layouts.txt r44/compare-shipped-shipped-again.txt
    fold "R4.4: the three helpers deleted from a copy of the GRUB 2.12 library, standing in for GRUB 2.14" r44/shipped-sim.txt r44/fix-sim.txt
    fold "R4.3 (GRUB 2.06): shipped package, fix, shipped package again (the fgrep lines come from scripts that GRUB ships)" r43/shipped-boot.txt r43/fix-boot.txt r43/shipped-again-boot.txt r43/layouts-list.txt r43/shipped-layouts.txt r43/fix-layouts.txt r43/compare-shipped-fix.txt r43/shipped-again-layouts.txt r43/compare-shipped-shipped-again.txt
    fold "Lint: syntax check, shellcheck on the changed script and both shellcheck commands of the CI check job, each run from the repository root" lint.txt
    printf 'Fixes QubesOS/qubes-issues#11415\n\n'
    cat "$(dirname "$VIS")/models-line.txt"
    printf '\nWritten with AI assistance.\n'
} > "$OUT"
