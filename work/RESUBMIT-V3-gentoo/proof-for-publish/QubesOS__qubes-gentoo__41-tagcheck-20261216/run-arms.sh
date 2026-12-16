#!/bin/bash
# Runs Portage on app-emulation/qubes-gui-common for every overlay arm and Git source.
# Usage (as root, inside the Gentoo system under test): run-arms.sh <dir with overlays/ and mirror/> <log dir>
set -u
B=$1
LOG=$2
PKG=app-emulation/qubes-gui-common
C2=21fab27f3f8de8d593afbc1aab7250cdc1cc6f98
mkdir -p "$LOG"
chown -R portage:portage "$B/mirror"

use_overlay() {
    rm -rf /var/db/repos/qubes
    cp -a "$B/overlays/$1" /var/db/repos/qubes
}

source_env() {
    SRC_ENV=(EGIT3_STORE_DIR="/var/tmp/git3-$1")
    rm -rf "/var/tmp/git3-$1"
    if [ "$2" != github ]; then
        SRC_ENV+=(EGIT_MIRROR_URI="file://$B/mirror/$2")
    fi
}

# run <label> <overlay arm> <source: github or a mirror name> <version> [VAR=value...]
run() {
    local label=$1 arm=$2 src=$3 ver=$4 rc skip=
    shift 4
    use_overlay "$arm"
    source_env "$label" "$src"
    [ "$ver" = 9999 ] && skip=--skip-manifest
    echo "=== $label: overlay $arm (eclass sha256 $(sha256sum /var/db/repos/qubes/eclass/qubes.eclass | cut -c1-16)), source $src, $PKG-$ver $*"
    echo "\$ ${SRC_ENV[*]} $* ebuild $skip /var/db/repos/qubes/$PKG/qubes-gui-common-$ver.ebuild clean prepare"
    env "${SRC_ENV[@]}" "$@" ebuild $skip "/var/db/repos/qubes/$PKG/qubes-gui-common-$ver.ebuild" clean prepare > "$LOG/$label.log" 2>&1
    rc=$?
    grep -E 'Fetching |Using EGIT_OVERRIDE|at the commit:|Signature verification failed|ERROR: |>>> Source prepared' "$LOG/$label.log" | sed 's/^/    /'
    echo "    rc=$rc"
}

consumer() {
    printf '#include <stdio.h>\n#include <qubes-gui-protocol.h>\nint main(void) { printf("installed header: protocol %%d.%%d\\n", QUBES_GUID_PROTOCOL_VERSION_MAJOR, QUBES_GUID_PROTOCOL_VERSION_MINOR); return 0; }\n' > /tmp/proto.c
    if gcc -o /tmp/proto /tmp/proto.c 2>/dev/null; then /tmp/proto; else echo "installed header: none (consumer does not compile)"; fi
}

# merge <label> <overlay arm> <source> : full emerge of 4.2.5, then what got installed
merge() {
    local label=$1 arm=$2 src=$3 rc
    use_overlay "$arm"
    source_env "$label" "$src"
    emerge --quiet --unmerge "$PKG" > /dev/null 2>&1
    echo "=== $label: overlay $arm, source $src, full emerge"
    echo "\$ ${SRC_ENV[*]} emerge --oneshot =$PKG-4.2.5"
    env "${SRC_ENV[@]}" emerge --oneshot "=$PKG-4.2.5" > "$LOG/$label.log" 2>&1
    rc=$?
    grep -E 'Fetching |at the commit:|Signature verification failed|ERROR: |Completed \(1 of 1\)' "$LOG/$label.log" | sed 's/^/    /'
    echo "    rc=$rc"
    echo "    installed: $(ls -d /var/db/pkg/$PKG-* 2>/dev/null | sed 's|/var/db/pkg/||' || true)"
    echo "    $(consumer)"
}

use_overlay stock
echo "host $(hostname), boot_id $(cat /proc/sys/kernel/random/boot_id), $(date -u +%FT%TZ)"
echo "$(emerge --version)"
echo "$(git --version), $(gpg --version | head -1)"
echo

echo "## The bug: stock release4.2 (b166e17) against bad sources"
run stock-genuine stock "${GENUINE:-github}" 4.2.5
run stock-lightweight stock lw 4.2.5
run stock-moved-object stock obj 4.2.5
run stock-unsigned-name stock unsigned 4.2.5
run stock-commit-override stock "${GENUINE:-github}" 4.2.5 EGIT_OVERRIDE_COMMIT_QUBESOS_QUBES_GUI_COMMON=$C2
echo
echo "## The fix (10ff3f4)"
run fix-genuine fix "${GENUINE:-github}" 4.2.5
run fix-lightweight fix lw 4.2.5
run fix-moved-object fix obj 4.2.5
run fix-unsigned-name fix unsigned 4.2.5
run fix-commit-override fix "${GENUINE:-github}" 4.2.5 EGIT_OVERRIDE_COMMIT_QUBESOS_QUBES_GUI_COMMON=$C2
echo
echo "## The fix reverted (d1f2e7e, same tree as stock)"
run reverted-lightweight reverted lw 4.2.5
run reverted-moved-object reverted obj 4.2.5
echo
echo "## Live ebuilds (a local -9999 copy, EGIT_COMMIT=HEAD)"
run stock-live-signed stock-live live-signed 9999
run stock-live-unsigned stock-live live-unsigned 9999
run fix-live-signed fix-live live-signed 9999
run fix-live-unsigned fix-live live-unsigned 9999
echo
echo "## Full emerge and an installed consumer"
merge merge-stock-lightweight stock lw
merge merge-fix-lightweight fix lw
merge merge-fix-genuine fix "${GENUINE:-github}"
