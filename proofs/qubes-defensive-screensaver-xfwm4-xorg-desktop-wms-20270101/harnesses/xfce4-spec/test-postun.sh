#!/bin/sh
# Usage: test-postun.sh <xfce4-settings-qubes.spec.in>
# Runs the %postun scriptlet of the spec for a package removal ($1 = 0) the
# way rpm does (/bin/sh, no -e), inside a scratch tree standing in for /etc,
# where only some of the replaced files have a backup: the others were never
# replaced because their trigger package was not installed.
# Exit: 0 all checks pass, 1 a check fails, 2 the test could not run.
spec=$1
[ -r "$spec" ] || { echo "setup error: cannot read $spec" >&2; exit 2; }

root=$(mktemp -d) || exit 2
trap 'rm -rf "$root"' EXIT
fails=0
check() { if [ "$2" -eq 0 ]; then echo "PASS: $1"; else echo "FAIL: $1"; fails=$((fails + 1)); fi; }

# The scriptlet body: from %postun up to the next section.
awk '/^%postun/ {on = 1; next} /^%files/ {on = 0} on' "$spec" \
    | sed "s|%{_sysconfdir}|$root/etc|g" > "$root/postun.sh"
grep -q REPLACEFILE "$root/postun.sh" || { echo "setup error: %postun not found" >&2; exit 2; }

xml=$root/etc/xdg/xfce4/xfconf/xfce-perchannel-xml
mkdir -p "$root/etc/xdg/xfce4/panel" "$xml"
# Qubes copies of all five files are installed ...
for f in "$root/etc/xdg/xfce4/panel/default.xml" "$xml/xsettings.xml" \
         "$xml/xfce4-session.xml" "$xml/xfce4-power-manager.xml" \
         "$xml/xfce4-keyboard-shortcuts.xml"; do
    echo qubes > "$f"
done
# ... but only the first two were replaced over a distribution file.
for f in "$root/etc/xdg/xfce4/panel/default.xml" "$xml/xsettings.xml"; do
    echo distribution > "$f.xfce4"
done

( cd "$root" && sh -c '
    set -- 0
    . ./postun.sh' ) >"$root/out" 2>&1
rc=$?
check "the scriptlet exits with status 0 on removal" $rc
[ ! -s "$root/out" ]
check "the scriptlet prints no error" $?
[ "$(cat "$root/etc/xdg/xfce4/panel/default.xml")" = distribution ]
check "panel file is restored from its backup" $?
[ "$(cat "$xml/xsettings.xml")" = distribution ]
check "xsettings file is restored from its backup" $?
[ ! -e "$xml/xsettings.xml.xfce4" ]
check "no backup is left behind" $?
[ -s "$root/out" ] && sed 's/^/  scriptlet: /' "$root/out"

[ "$fails" -eq 0 ]
exit $?
