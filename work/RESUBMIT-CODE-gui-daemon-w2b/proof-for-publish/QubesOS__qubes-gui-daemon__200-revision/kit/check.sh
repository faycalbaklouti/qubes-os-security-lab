#!/bin/bash
# check.sh <ref> <tag>: what CI and the repository guide run for one ref (inside the container, /w = build dir)
set -uo pipefail
ref=$1 tag=$2
d=$(mktemp -d)
git -C /w/qubes-gui-daemon archive "$ref" | tar -x -C "$d"
cd "$d"
echo "== $tag $(git -C /w/qubes-gui-daemon rev-parse "$ref")"
if make all BACKEND_VMM=xen > "/w/logs/make-$tag.log" 2>&1; then
    echo "make all BACKEND_VMM=xen: OK ($(grep -c -- ' -Werror' "/w/logs/make-$tag.log") compiler calls with -Werror, $(grep -ci 'warning:' "/w/logs/make-$tag.log") warnings)"
else
    tail -30 "/w/logs/make-$tag.log"; echo "make all BACKEND_VMM=xen: FAIL"
fi
if black -l80 -v --diff --color --check --extend-exclude artifacts/ qubesguidaemon > "/w/logs/black-$tag.log" 2>&1; then
    echo "black: OK ($(tail -1 "/w/logs/black-$tag.log"))"
else
    tail -20 "/w/logs/black-$tag.log"; echo "black: FAIL"
fi
rm -rf "$d"
