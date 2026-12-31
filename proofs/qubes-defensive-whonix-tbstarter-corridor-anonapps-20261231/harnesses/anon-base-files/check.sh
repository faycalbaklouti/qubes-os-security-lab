#!/bin/bash
# check.sh CHECKOUT BASE_COMMIT DEPS_DIR REPOS_DIR
#
# For anon-gw-base-files and anon-ws-base-files. Runs the real postinst in a
# private mount namespace with an overlay on /boot (the host keeps its files),
# a stub of update-grub, and /dev/fd when the host has none.

SRC="$(cd "$1" && pwd)"
BASE="$2"
source "$(dirname "$0")/../common/lib.sh"

T="$(mktemp -d /tmp/check-anon-base-files.XXXXXX)"
chmod 755 "$T"
trap 'rm -rf "$T"' EXIT
STUBS="$T/stubs"
mkdir -p "$STUBS"

if [[ -e "$SRC/debian/anon-gw-base-files.postinst" ]]; then
    POSTINST="$SRC/debian/anon-gw-base-files.postinst"
    BASE_POSTINST=debian/anon-gw-base-files.postinst
    THEME=whonix-gateway
else
    POSTINST="$SRC/debian/anon-ws-base-files.postinst"
    BASE_POSTINST=debian/anon-ws-base-files.postinst
    THEME=whonix-workstation
fi

cat > "$STUBS/update-grub" << EOF
#!/bin/sh
echo called > "$T/update-grub-called"
EOF
chmod 755 "$STUBS/update-grub"

# run_postinst PREP: PREP (shell commands) is run as root in the namespace before the postinst starts
run_postinst() {
    rm -f "$T/update-grub-called" "$T/stdout" "$T/stderr"
    local up
    up="$(mktemp -d "$T/up.XXXXXX")"
    unshare --mount env "UP=$up" "PREP=$1" "STUBS=$STUBS" "POSTINST=$POSTINST" "HARNESS=$HARNESS_COMMON" bash -c '
        mkdir -p "$UP/u" "$UP/w"
        mount -t overlay overlay -o "lowerdir=/boot,upperdir=$UP/u,workdir=$UP/w" /boot
        eval "$PREP"
        cd /
        PATH="$STUBS:$PATH" "$HARNESS/with-dev-fd" bash "$POSTINST" configure
        echo "rc=$?" > "$UP/rc"
        ls /boot/grub/themes/'"$THEME"' > "$UP/theme-files" 2>&1
        cat /boot/grub/themes/'"$THEME"'/*.txt > "$UP/theme-content" 2>&1
    ' > "$T/stdout" 2> "$T/stderr"
    RC="$(cat "$up/rc" 2> /dev/null)"
    THEME_FILES="$(cat "$up/theme-files" 2> /dev/null)"
    THEME_CONTENT="$(cat "$up/theme-content" 2> /dev/null)"
}

run_postinst "mkdir -p /boot/grub/themes/$THEME"
equal "postinst-succeeds-without-the-shared-theme-folder" "rc=0" "$RC"
lacks "postinst-prints-no-error-without-the-shared-theme-folder" "No such file" "$(cat "$T/stderr")"
ok "postinst-runs-update-grub-without-the-shared-theme-folder" test -e "$T/update-grub-called"

run_postinst "mkdir -p /boot/grub/themes/$THEME /boot/grub/themes/dist-common/sub
echo common > /boot/grub/themes/dist-common/theme-common.txt
echo nested > /boot/grub/themes/dist-common/sub/nested.txt
echo stale > /boot/grub/themes/$THEME/theme-common.txt"
equal "postinst-succeeds-with-the-shared-theme-folder" "rc=0" "$RC"
contains "postinst-copies-the-shared-theme-files" "common" "$THEME_CONTENT"
lacks "postinst-replaces-a-stale-theme-file" "stale" "$THEME_CONTENT"
contains "postinst-copies-a-folder-of-the-shared-theme" "sub" "$THEME_FILES"
ok "postinst-runs-update-grub-with-the-shared-theme-folder" test -e "$T/update-grub-called"

# --- the comment in 40_workstation.conf
if [[ -e "$SRC/etc/wlr-resize-watcher.d/40_workstation.conf" ]]; then
    NAMED="$(sed -n 's/^## Please use "\(.*\)" for your custom$/\1/p' "$SRC/etc/wlr-resize-watcher.d/40_workstation.conf")"
    equal "comment-names-the-folder-of-the-file" "/etc/wlr-resize-watcher.d/50_user.conf" "$NAMED"
fi

# --- syntax and shellcheck
ok "bash-syntax-postinst" bash -n "$POSTINST"
git -C "$SRC" show "$BASE:$BASE_POSTINST" > "$T/base-postinst"
shellcheck_new "shellcheck-no-new-findings-postinst" bash "$T/base-postinst" "$POSTINST"
