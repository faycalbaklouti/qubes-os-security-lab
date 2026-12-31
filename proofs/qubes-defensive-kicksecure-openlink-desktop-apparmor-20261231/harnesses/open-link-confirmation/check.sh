#!/bin/bash
# Checks one checkout of open-link-confirmation.
#
#   check.sh CHECKOUT
#
# Prints one PASS or FAIL line per check. The real script runs with the real
# xdg-open, xdg-mime and file. A private mount namespace puts stand-ins for the
# dialogs, the browser, the editor and the helper-scripts functions at the paths
# that the script uses. Needs root, unshare, xdg-utils and the file command.

HERE="$(cd "$(dirname "$0")" && pwd)"

pass() { echo "PASS: $1"; }
fail() { echo "FAIL: $1"; [ -z "${2:-}" ] || echo "    $2"; }
check() {   # NAME COMMAND...
    local name=$1
    shift
    if "$@" > /dev/null 2>&1; then pass "$name"; else fail "$name"; fi
}

if [ "${1:-}" != '--inner' ]; then
    CHECKOUT="$(cd "$1" && pwd)"
    links="$(grep -F user-environment-generators "$CHECKOUT/debian/open-link-confirmation.links")"
    check "the user manager environment is generated from the profile.d script" \
        [ "$links" = '/usr/libexec/helper-scripts/env-generator-emit /usr/lib/systemd/user-environment-generators/15_open_link_confirmation' ]
    check "the profile.d script of that name exists" \
        test -f "$CHECKOUT/etc/profile.d/15_open_link_confirmation.sh"
    exec unshare -m --propagation private bash "$0" --inner "$CHECKOUT"
fi

CHECKOUT=$2
SCRIPT="$CHECKOUT/usr/libexec/open-link-confirmation/open-link-confirmation"
T="$(mktemp -d)"
trap 'rm -rf -- "$T"' EXIT
chmod 755 "$T"
export LOG_DIR="$T/log"
mkdir -p "$LOG_DIR" "$T/home" "$T/hs/usr/libexec/helper-scripts"
cp "$HERE"/stubs/helper-scripts/* "$T/hs/usr/libexec/helper-scripts/"

for dir in /usr/bin /usr/libexec /usr/share; do
    name="$(echo "$dir" | tr / _)"
    mkdir -p "$T/up$name" "$T/work$name"
    mount -t overlay overlay -o "lowerdir=$dir,upperdir=$T/up$name,workdir=$T/work$name" "$dir" || exit 2
done
cp "$HERE"/stubs/bin/sanitize-string "$HERE"/stubs/bin/get-kernel-param "$HERE"/stubs/bin/app /usr/bin/
chmod +x /usr/bin/sanitize-string /usr/bin/get-kernel-param /usr/bin/app
for name in torbrowser featherpad viewer-stub; do ln -s app "/usr/bin/$name"; done
ln -s "$SCRIPT" /usr/bin/x-www-browser
mkdir -p /usr/libexec/msgcollector
cp "$HERE"/stubs/msgcollector/* /usr/libexec/msgcollector/
chmod +x /usr/libexec/msgcollector/*

mkdir -p "$T/xdg"
cp -r "$HERE"/stubs/xdg/applications "$T/xdg/"
printf '<html></html>\n' > "$T/page.html"
printf '<?xml version="1.0"?>\n<root/>\n' > "$T/page.xml"
printf 'text\n' > "$T/note.txt"
printf '<html></html>\n' > "$T/my page.html"
printf 'text\n' > "$T/my note.txt"

# The environment that open-link-confirmation sets for a session.
export HOME="$T/home" HELPER_SCRIPTS_PATH="$T/hs" DE=generic
# xdg-open starts desktop entries only when it sees a display. Nothing connects to it.
export DISPLAY=:99
export BROWSER="$SCRIPT"
export XDG_DATA_DIRS="$T/xdg:$CHECKOUT/usr/share/open-link-confirmation/xdg-override/:$CHECKOUT/usr/share:/usr/share"
export XDG_CONFIG_DIRS="$CHECKOUT/usr/share/open-link-confirmation/:/etc/xdg"
unset XDG_CONFIG_HOME XDG_DATA_HOME

lines() { if [ -f "$LOG_DIR/$1" ]; then wc -l < "$LOG_DIR/$1"; else echo 0; fi; }
reset() { rm -f "$LOG_DIR"/*; }
both() { [ "$1" = "$2" ] && [ "$3" = "$4" ]; }
# Runs a command at most 60 seconds, so that endless recursion ends.
run() { timeout --kill-after=5 60 "$@" > /dev/null 2>&1; }

reset
run xdg-open "$T/page.html"
dialogs="$(lines dialogs)"
apps="$(grep -c "^torbrowser|.*|$T/page.html\$" "$LOG_DIR/apps" 2> /dev/null)"
check "xdg-open on a local .html file shows one dialog" [ "$dialogs" = 1 ]
check "xdg-open on a local .html file opens it in the browser" [ "$apps" = 1 ]

reset
run "$SCRIPT" "$T/page.html"
check "x-www-browser on a local .html file shows one dialog and opens it" \
    both "$(lines dialogs)" 1 "$(lines apps)" 1

reset
run xdg-open "$T/page.xml"
check "xdg-open on a local .xml file shows one dialog and opens it" \
    both "$(lines dialogs)" 1 "$(lines apps)" 1

reset
run "$SCRIPT" "$T/note.txt"
check "a text file still goes to the application that handles text" \
    both "$(lines dialogs)" 1 "$(cut -d'|' -f1,3 "$LOG_DIR/apps")" "viewer-stub|$T/note.txt"

printf '\000\001\002\003\377\376' > "$T/data.bin"
reset
run xdg-open "$T/data.bin"
check "xdg-open on a file that no application handles shows one dialog and opens it" \
    both "$(lines dialogs)" 1 "$(lines apps)" 1

reset
run "$SCRIPT" https://example.org/
check "a link is confirmed and opened in the browser" \
    both "$(lines dialogs)" 1 "$(cat "$LOG_DIR/apps")" "torbrowser|<unset>|https://example.org/"

reset
link_confirmation_for_links=0 run "$SCRIPT" https://example.org/
check "a link is opened without a dialog when links need no confirmation" \
    both "$(lines dialogs)" 0 "$(lines apps)" 1

reset
link_confirmation_for_links=0 link_confirmation_for_files=1 run "$SCRIPT" "file://$T/page.html"
check "a file:// URI of a file is confirmed like a file" \
    both "$(lines dialogs)" 1 "$(cat "$LOG_DIR/apps")" "torbrowser|<unset>|file://$T/page.html"

# With links unconfirmed and files confirmed, a dialog shows that the script
# took the URI for a file.
file_dialogs() {   # ARGUMENT...
    reset
    link_confirmation_for_links=0 link_confirmation_for_files=1 run "$@"
    lines dialogs
}
file_uri_confirmed() {   # URI
    [ "$(file_dialogs "$SCRIPT" "$1")" = 1 ]
}
check "a file: URI in capital letters is confirmed like a file" file_uri_confirmed "FILE://$T/page.html"
check "a file: URI with the host localhost is confirmed like a file" file_uri_confirmed "file://localhost$T/page.html"
check "a file: URI with a fragment is confirmed like a file" file_uri_confirmed "file://$T/page.html#top"
check "a file: URI with a query is confirmed like a file" file_uri_confirmed "file://$T/page.html?k=v"
check "a file: URI with an escaped space is confirmed like a file" file_uri_confirmed "file://$T/my%20page.html"
check "a file: URI of a missing file is confirmed like a file" file_uri_confirmed file:///nonexistent/page.html
check "a file: URI of another host is confirmed like a file" file_uri_confirmed file://example.org/page.html

reset
link_confirmation_for_links=1 run "$SCRIPT" "file://$T/my%20note.txt"
check "a file: URI with an escaped space goes to the application of the file" \
    both "$(lines dialogs)" 1 "$(cut -d'|' -f1,3 "$LOG_DIR/apps")" "viewer-stub|$T/my note.txt"

# xdg-open knows only a lower case file:/// URI, so the script has to give it
# the path of the file.
viewer_gets() {   # URI PATH
    reset
    link_confirmation_for_links=1 run "$SCRIPT" "$1"
    both "$(lines dialogs)" 1 "$(cut -d'|' -f1,3 "$LOG_DIR/apps")" "viewer-stub|$2"
}
check "FILE:/// URI of a text file goes to the application of the file" \
    viewer_gets "FILE://$T/note.txt" "$T/note.txt"
check "FILE:/// URI with an escaped space of a text file goes to the application of the file" \
    viewer_gets "FILE://$T/my%20note.txt" "$T/my note.txt"
check "file://localhost URI of a text file goes to the application of the file" \
    viewer_gets "file://localhost$T/note.txt" "$T/note.txt"
check "file:// URI of a text file with a fragment goes to the application of the file" \
    viewer_gets "file://$T/note.txt#top" "$T/note.txt"
check "file:// URI of a text file with a query goes to the application of the file" \
    viewer_gets "file://$T/note.txt?k=v" "$T/note.txt"

reset
link_confirmation_for_links=1 link_confirmation_for_files=0 run "$SCRIPT" "file://$T/page.html"
check "a file:// URI of a file is opened without a dialog when files need no confirmation" \
    both "$(lines dialogs)" 0 "$(lines apps)" 1

reset
LC_ALL=en_US.UTF-8 run "$SCRIPT" https://example.org/
check "the browser gets the locale of the caller" \
    [ "$(cat "$LOG_DIR/apps")" = "torbrowser|en_US.UTF-8|https://example.org/" ]
check "the script runs its own commands in the C locale" \
    [ "$(sort -u "$LOG_DIR/sanitize-locale")" = C ]

reset
run "$SCRIPT" https://example.org/
check "the browser gets no LC_ALL when the caller had none" \
    [ "$(cat "$LOG_DIR/apps")" = "torbrowser|<unset>|https://example.org/" ]

# On a gateway a file is opened in the editor, without confirmation.
mkdir -p /usr/share/anon-gw-base-files
touch /usr/share/anon-gw-base-files/gateway
reset
LC_ALL=en_US.UTF-8 run "$SCRIPT" "file://$T/note.txt"
check "the editor on a gateway gets the path of a file:// URI and the locale of the caller" \
    [ "$(cat "$LOG_DIR/apps")" = "featherpad|en_US.UTF-8|$T/note.txt" ]

reset
LC_ALL=en_US.UTF-8 run "$SCRIPT" "FILE://localhost$T/my%20note.txt#top"
check "the editor on a gateway gets the decoded path of a file: URI without the fragment" \
    [ "$(cat "$LOG_DIR/apps")" = "featherpad|en_US.UTF-8|$T/my note.txt" ]

reset
(cd "$T" && run "$SCRIPT" file://page.html)
check "the editor on a gateway is not started for a file: URI of another host" \
    [ "$(lines apps)" = 0 ]
