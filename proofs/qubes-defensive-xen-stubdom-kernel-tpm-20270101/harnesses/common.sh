# Helpers shared by verify.sh and the harness runner. Source this file.

CFLAGS_BASE="-std=gnu11 -g -O1 -fno-omit-frame-pointer \
    -fsanitize=address,undefined -fno-sanitize-recover=undefined \
    -Wall -Wextra -Werror"

# post_image FILE START_RE [END_RE]
#
# Prints the lines a patch file leaves in the new file (context and added
# lines, prefix removed), starting at the first line that matches START_RE.
# The block ends before the first line that matches END_RE, before the first
# empty line when END_RE is not given, or at the end of the hunk. With
# ACROSS_HUNKS set, it goes on into the next hunk of the same file and
# skips the lines between the hunks.
post_image() {
    START_RE="$2" END_RE="${3:-}" ACROSS="${ACROSS_HUNKS:-}" awk '
        /^diff --git/ { in_diff = 1; next }
        !in_diff { next }
        /^@@ / { if (on && ENVIRON["ACROSS"] == "") exit; next }
        /^\+\+\+ / || /^--- / { next }
        {
            c = substr($0, 1, 1)
            if (c == "-" || c == "\\") next
            if (c != "+" && c != " " && $0 != "") next
            line = substr($0, 2)
            if (!on) {
                if (line ~ ENVIRON["START_RE"]) on = 1; else next
            } else if (ENVIRON["END_RE"] != "" ? line ~ ENVIRON["END_RE"] : line == "") {
                exit
            }
            print line
        }' "$1"
}

# fragment OUTFILE FILE START_RE [END_RE]: post_image that must not be empty
fragment() {
    post_image "${@:2}" >"$1"
    if [ ! -s "$1" ]; then
        echo "no lines matching '$3' in $2" >&2
        return 1
    fi
}
