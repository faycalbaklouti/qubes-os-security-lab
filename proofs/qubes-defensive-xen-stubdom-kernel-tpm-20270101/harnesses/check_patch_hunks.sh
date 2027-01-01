#!/bin/bash
# Checks that every hunk of a patch file has the line counts and the new
# start line its header states, that git can parse the whole diff, and that
# no hunk has fewer context lines after its changes than before them. GNU
# patch (the %autosetup -p1 of the Qubes spec files) takes such a hunk for
# one at the end of the file and rejects it anywhere else.
# usage: check_patch_hunks.sh PATCH_FILE
set -u
patch_file="$1"

git apply --numstat "$patch_file" >/dev/null || {
    echo "git cannot parse $patch_file" >&2
    exit 1
}

awk -v name="$patch_file" '
    function finish() {
        if (in_hunk && (old_left != 0 || new_left != 0)) {
            printf "%s: hunk at old line %d is short by %d old and %d new lines\n", name, old_start, old_left, new_left
            bad = 1
        }
        if (in_hunk && trailing < leading) {
            printf "%s: hunk at old line %d has %d context lines before its changes and %d after\n", name, old_start, leading, trailing
            bad = 1
        }
        in_hunk = 0
    }
    /^diff --git/ { finish(); delta = 0; next }
    /^@@ / {
        finish()
        if (!match($0, /^@@ -[0-9]+(,[0-9]+)? \+[0-9]+(,[0-9]+)? @@/)) { print name ": bad hunk header: " $0; bad = 1; next }
        split($2, o, ","); split($3, n, ",")
        old_start = substr(o[1], 2) + 0
        old_left = (o[2] == "" ? 1 : o[2] + 0)
        new_start = substr(n[1], 2) + 0
        new_left = (n[2] == "" ? 1 : n[2] + 0)
        if (new_start != old_start + delta) {
            printf "%s: hunk at old line %d starts at new line %d, expected %d\n", name, old_start, new_start, old_start + delta
            bad = 1
        }
        delta += new_left - old_left
        in_hunk = 1
        leading = 0
        trailing = 0
        changed = 0
        next
    }
    in_hunk && (old_left > 0 || new_left > 0) {
        c = substr($0, 1, 1)
        if (c == " " || $0 == "") {
            old_left--; new_left--
            if (changed) trailing++; else leading++
        }
        else if (c == "-") { old_left--; changed = 1; trailing = 0 }
        else if (c == "+") { new_left--; changed = 1; trailing = 0 }
        else if (c == "\\") { }
        else { printf "%s: unexpected line inside a hunk: %s\n", name, $0; bad = 1 }
        if (old_left < 0 || new_left < 0) {
            printf "%s: hunk at old line %d is longer than its header says\n", name, old_start
            bad = 1; old_left = 0; new_left = 0
        }
        next
    }
    in_hunk && (substr($0, 1, 1) == " " || substr($0, 1, 1) == "+") {
        printf "%s: hunk at old line %d is longer than its header says\n", name, old_start
        bad = 1
        next
    }
    END { finish(); exit bad }
' "$patch_file"
