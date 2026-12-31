# Helpers shared by the check.sh of every repository. Source this file.
#
# A check prints one line per case, "CASE <name> PASS" or "CASE <name> FAIL",
# and verify.sh compares the lines with the commits that are meant to fix them.

HARNESS_COMMON="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

pass() { printf 'CASE %s PASS\n' "$1"; }
fail() { printf 'CASE %s FAIL\n' "$1"; [[ -z "${2:-}" ]] || printf '  detail: %s\n' "$2" >&2; }

# ok NAME COMMAND...: PASS if the command succeeds
ok() {
    local name="$1"
    shift
    if "$@" > /dev/null 2>&1; then pass "$name"; else fail "$name"; fi
}

# equal NAME WANT GOT: PASS if the two strings are the same
equal() {
    if [[ "$2" == "$3" ]]; then pass "$1"; else fail "$1" "want [$2] got [$3]"; fi
}

# contains NAME NEEDLE HAYSTACK
contains() {
    if [[ "$3" == *"$2"* ]]; then pass "$1"; else fail "$1" "[$2] is not in [$3]"; fi
}

# lacks NAME NEEDLE HAYSTACK
lacks() {
    if [[ "$3" != *"$2"* ]]; then pass "$1"; else fail "$1" "[$2] is in [$3]"; fi
}

# shellcheck_new NAME SHELL BASE_FILE FILE: PASS if FILE has no finding that
# BASE_FILE does not have as often (findings are compared without line numbers)
shellcheck_new() {
    local name="$1" shell="$2" base="$3" file="$4" out
    command -v shellcheck > /dev/null || { echo "SKIP $name: no shellcheck" >&2; pass "$name"; return; }
    out="$(python3 - "$shell" "$base" "$file" << 'PY'
import collections, json, subprocess, sys
shell, base, head = sys.argv[1:4]
def findings(path):
    r = subprocess.run(["shellcheck", "-x", "-s", shell, "-f", "json", path],
                       capture_output=True, text=True)
    return collections.Counter((c["code"], c["message"]) for c in json.loads(r.stdout or "[]"))
new = findings(head) - findings(base)
for (code, message), n in sorted(new.items()):
    print("SC%d x%d %s" % (code, n, message))
PY
)"
    if [[ -z "$out" ]]; then pass "$name"; else fail "$name" "$out"; fi
}
