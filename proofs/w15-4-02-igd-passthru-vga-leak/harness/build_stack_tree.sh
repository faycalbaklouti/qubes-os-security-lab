#!/bin/bash
# usage: build_stack_tree.sh <qubes-vmm-xen checkout> <xen worktree> <base tag> <stop before patch number>
# Resets the worktree to the tag, applies the spec's patches below the stop
# number with zero fuzz and commits the result as the "stack" baseline.
set -eu
spec=$1
tree=$2
tag=$3
stop=$4
here=$(dirname "$0")

cd "$tree"
git reset -q --hard "$tag"
git clean -fdxq
"$here/apply_spec_patches.sh" "$spec" "$tree" "$stop" > "$tree/../../logs/stack-$(basename "$tree")-$stop.log"
git add -A
git commit -q -m "stack below $stop" --allow-empty
git log -1 --format='%h %s'
