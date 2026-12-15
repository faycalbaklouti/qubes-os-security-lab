#!/bin/bash
# $1 = label, $2 = qopen-in-vm binary
L=$1; B=$2
cd ~ && rm -rf u12q && mkdir u12q && cd u12q
d=$PWD; seg=$(printf 'd%.0s' $(seq 1 60))
for i in 1 2 3 4; do d=$d/$seg$i; done
mkdir -p "$d"; f=$d/notes.txt; echo original > "$f"
echo "[$L] binary $B sha256 $(sha256sum < $B | cut -c1-16) path length ${#f}"
# A: normal deep path; stdin plays the role of the edited content coming back from the other qube
echo edited-A | $B "$f" > /dev/null 2>/tmp/err.$L; rc=$?
echo "[$L] A deep path, writable dirs: rc=$rc content=$(cat "$f") stray: $(find ~/u12q -type f ! -name notes.txt | wc -l)"
# B: same deep path, but the file's own directory is read-only
echo original > "$f"; chmod 0555 "$d"
echo edited-B | $B "$f" > /dev/null 2>/tmp/errB.$L; rc=$?
chmod 0755 "$d"
echo "[$L] B read-only dir: rc=$rc content=$(cat "$f") stderr=$(tr '\n' ' ' < /tmp/errB.$L | sed "s|$HOME|~|g; s|$seg|<60xd>|g" | cut -c1-260)"
echo "[$L] B stray files: $(find ~/u12q -type f ! -name notes.txt | sed "s|$HOME|~|g; s|$seg|<60xd>|g" | tr '\n' ' ') /tmp copies: $(ls /tmp/file_edited_in_dvm.* 2>/dev/null | wc -l)"
# C: short path regression
mkdir -p ~/u12q/s && echo original > ~/u12q/s/a.txt
echo edited-C | $B ~/u12q/s/a.txt > /dev/null 2>&1; echo "[$L] C short path: rc=$? content=$(cat ~/u12q/s/a.txt) stray: $(ls -A ~/u12q/s | grep -vc '^a.txt$')"
rm -f /tmp/file_edited_in_dvm.*
