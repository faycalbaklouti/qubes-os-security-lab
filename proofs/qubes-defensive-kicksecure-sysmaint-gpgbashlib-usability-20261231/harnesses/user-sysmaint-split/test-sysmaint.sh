#!/bin/bash
# Checks the changed scripts of user-sysmaint-split in the tree TREE. Every
# script runs with fake commands, and a copy of it points the absolute paths
# to a temporary directory.
#
# Usage: test-sysmaint.sh TREE

TREE=$(cd "$1" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
source "$HERE/../lib.sh"
WORK=$(mktemp -d /tmp/test-sysmaint.XXXXXX)
trap 'rm -rf -- "$WORK"' EXIT
mkdir "$WORK/bin"
export LOG_FILE=$WORK/log
LIBEXEC=$TREE/usr/libexec/user-sysmaint-split

# --- post-install script: the boot mode of a template and of a standalone qube

POST_INSTALL=$TREE/usr/share/user-sysmaint-split/conf/qubes_post-install.d_21-qubes-persistent-mode-sysmaint.sh
sed "s|/run/qubes/this-is-templatevm|$WORK/this-is-templatevm|g" "$POST_INSTALL" > "$WORK/post-install.sh"
make_logging_stub "$WORK/bin/qvm-features-request"

run_post_install() {   # in a template (yes or no)
    : > "$LOG_FILE"
    rm -f "$WORK/this-is-templatevm"
    [ "$1" = yes ] && touch "$WORK/this-is-templatevm"
    PATH="$WORK/bin:$PATH" bash "$WORK/post-install.sh"
}

run_post_install no
check "standalone qube: boot-mode.standalone-default is requested as default" \
    grep -qxF "boot-mode.standalone-default=default" "$LOG_FILE"
check "standalone qube: boot-mode.active is not requested" \
    bash -c '! grep -q "^boot-mode.active=" "$1"' _ "$LOG_FILE"
run_post_install yes
check "template: boot-mode.active is requested as sysmaint" \
    grep -qxF "boot-mode.active=sysmaint" "$LOG_FILE"
check "template: boot-mode.standalone-default is requested as default" \
    grep -qxF "boot-mode.standalone-default=default" "$LOG_FILE"

# --- remove_sysmaint_qubes

mkdir "$WORK/fn"
sed -n '/^remove_sysmaint_qubes() {/,/^}/p' "$LIBEXEC/sysmaint-boot" \
    | sed -e "s|/run/qubes/this-is-templatevm|$WORK/this-is-templatevm|g" \
          -e 's|/usr/bin/passwordless-root|passwordless-root|' > "$WORK/fn/remove.sh"
make_logging_stub "$WORK/bin/dummy-dependency"
printf '%s\n' '#!/bin/sh' 'echo "passwordless-root" >> "$LOG_FILE"' > "$WORK/bin/passwordless-root"
cat > "$WORK/bin/qubesdb-read" <<'EOF'
#!/bin/sh
[ "$1" = /qubes-vm-persistence ] && echo "$PERSISTENCE"
EOF
cat > "$WORK/bin/accountctl" <<'EOF'
#!/bin/sh
# accountctl user COMMAND, answers from the variables PASS_LOCKED and PASS_EMPTY
case "$2" in
    is-pass-locked) [ "$PASS_LOCKED" = yes ] ;;
    is-pass-empty) [ "$PASS_EMPTY" = yes ] ;;
    *) exit 2 ;;
esac
EOF
chmod +x "$WORK/bin/passwordless-root" "$WORK/bin/qubesdb-read" "$WORK/bin/accountctl"

run_remove() {   # persistence, template (yes or no), password locked, password empty
    : > "$LOG_FILE"
    rm -f "$WORK/this-is-templatevm"
    [ "$2" = yes ] && touch "$WORK/this-is-templatevm"
    PERSISTENCE=$1 PASS_LOCKED=$3 PASS_EMPTY=$4 PATH="$WORK/bin:$PATH" bash -c \
        'source "$1"; remove_sysmaint_qubes' _ "$WORK/fn/remove.sh" > /dev/null 2>&1
}
purged() { grep -q '^--yes --purge user-sysmaint-split' "$LOG_FILE"; }
rooted() { grep -qx passwordless-root "$LOG_FILE"; }

run_remove rw-only no yes no
check "AppVM: the package is removed" purged
check "AppVM, locked password: passwordless-root runs" rooted
run_remove full yes yes no
check "template: the package stays" bash -c '! grep -q purge "$1"' _ "$LOG_FILE"
run_remove full no yes no
check "standalone qube (persistence full): the package stays" \
    bash -c '! grep -q purge "$1"' _ "$LOG_FILE"
run_remove full no yes no
check "standalone qube: passwordless-root does not run" bash -c '! grep -qx passwordless-root "$1"' _ "$LOG_FILE"
run_remove rw-only no no yes
check "AppVM, empty password: passwordless-root runs" rooted
run_remove rw-only no no no
check "AppVM, password neither locked nor empty: passwordless-root does not run" \
    bash -c '! grep -qx passwordless-root "$1"' _ "$LOG_FILE"

# --- qubes-rpc-block

mkdir "$WORK/rpc"
ln -s "$LIBEXEC/qubes-rpc-block" "$WORK/rpc/qubes.PdfConvert"
make_logging_stub "$WORK/bin/logger"
printf '%s\n' '#!/bin/sh' 'echo "Cannot autolaunch D-Bus without X11" >&2' 'exit 1' > "$WORK/bin/notify-send"
chmod +x "$WORK/bin/notify-send"
: > "$LOG_FILE"
PATH="$WORK/bin:$PATH" "$WORK/rpc/qubes.PdfConvert" > "$WORK/block.out" 2> "$WORK/block.err"
block_rc=$?
check "blocked service, notify-send fails: the message is logged" \
    grep -q "qubes.PdfConvert' is prohibited" "$LOG_FILE"
check "blocked service: nothing goes to standard output" test ! -s "$WORK/block.out"
check "blocked service: the message goes to standard error" \
    grep -q "qubes.PdfConvert' is prohibited" "$WORK/block.err"
check "blocked service: the exit status is not 0 (rc=$block_rc)" test "$block_rc" != 0
printf '%s\n' '#!/bin/sh' 'exit 0' > "$WORK/bin/notify-send"
: > "$LOG_FILE"
PATH="$WORK/bin:$PATH" "$WORK/rpc/qubes.PdfConvert" > /dev/null 2>&1
block_rc=$?
check "blocked service, notify-send works: the message is logged" \
    grep -q "qubes.PdfConvert' is prohibited" "$LOG_FILE"
check "blocked service, notify-send works: the exit status is not 0 (rc=$block_rc)" test "$block_rc" != 0

BLOCKS=$TREE/usr/share/user-sysmaint-split/qubes-rpc-blocks
for service in qubes.OpenURL qubes.TemplateDownload qubes.PdfConvert qubes.TemplateSearch \
    qubes.OpenInVM qubes.ImgConvert qubes.Filecopy; do
    check "$service is in the list of blocked services" grep -qxF "$service" "$BLOCKS"
done

# --- policy-rc.d

printf '%s\n' '#!/bin/sh' 'echo sysmaint' > "$WORK/bin/get-kernel-param"
cat > "$WORK/bin/systemctl" <<'EOF'
#!/bin/sh
[ "$1" = is-active ] && echo "$UNIT_STATE"
exit 0
EOF
chmod +x "$WORK/bin/get-kernel-param" "$WORK/bin/systemctl"

policy_rc() {   # unit state, arguments of policy-rc.d
    local state=$1
    shift
    UNIT_STATE=$state PATH="$WORK/bin:$PATH" "$LIBEXEC/policy-rc.d" "$@" > /dev/null 2>&1
    echo $?
}
check "policy-rc.d: stop is permitted" test "$(policy_rc inactive tor stop)" = 0
check "policy-rc.d: force-stop is permitted" test "$(policy_rc inactive tor force-stop)" = 0
check "policy-rc.d: start is denied" test "$(policy_rc active tor start)" = 101
for action in restart try-restart reload force-reload reload-or-restart; do
    check "policy-rc.d: $action of an active unit is permitted" test "$(policy_rc active tor "$action")" = 0
    check "policy-rc.d: $action of an inactive unit is denied" test "$(policy_rc inactive tor "$action")" = 101
done
check "policy-rc.d: an empty action is denied" test "$(policy_rc active tor "")" = 101
check "policy-rc.d: a call with one argument is denied" test "$(policy_rc active tor)" = 101
check "policy-rc.d: a call without arguments is denied" test "$(policy_rc active)" = 101
check "policy-rc.d: --list is permitted" test "$(policy_rc active --list)" = 0
check "policy-rc.d: --quiet start is denied" test "$(policy_rc active --quiet tor start)" = 101
printf '%s\n' '#!/bin/sh' 'echo user' > "$WORK/bin/get-kernel-param"
check "policy-rc.d: outside a sysmaint session everything is permitted" test "$(policy_rc inactive tor start)" = 0

# --- prerm: the policy-rc.d alternative

ALT=$WORK/alternatives
mkdir -p "$ALT/admin" "$ALT/links" "$WORK/usr-sbin"
printf '%s\n' '#!/bin/sh' > "$WORK/policy-rc.d"
chmod +x "$WORK/policy-rc.d"
cat > "$WORK/bin/update-alternatives" <<EOF
#!/bin/sh
exec /usr/bin/update-alternatives --altdir "$ALT/links" --admindir "$ALT/admin" "\$@"
EOF
printf '%s\n' '#!/bin/sh' 'exit 0' > "$WORK/bin/deb-systemd-helper"
printf '%s\n' '#!/bin/sh' 'exit 0' > "$WORK/sysmaint-boot-stub"
chmod +x "$WORK/bin/update-alternatives" "$WORK/bin/deb-systemd-helper" "$WORK/sysmaint-boot-stub"
# The command of postinst, with the target in the temporary directory.
grep '^ *update-alternatives --install' "$TREE/debian/user-sysmaint-split.postinst" \
    | sed -e "s|/usr/sbin/policy-rc.d|$WORK/usr-sbin/policy-rc.d|" \
          -e "s|/usr/libexec/user-sysmaint-split/policy-rc.d|$WORK/policy-rc.d|" > "$WORK/install.sh"
PATH="$WORK/bin:$PATH" bash "$WORK/install.sh" > /dev/null 2>&1
check "postinst registers the policy-rc.d alternative" test -L "$WORK/usr-sbin/policy-rc.d"
sed -e "s|/usr/libexec/user-sysmaint-split/policy-rc.d|$WORK/policy-rc.d|g" \
    -e "s|/usr/libexec/user-sysmaint-split/sysmaint-boot|$WORK/sysmaint-boot-stub|" \
    "$TREE/debian/user-sysmaint-split.prerm" > "$WORK/prerm"
PATH="$WORK/bin:$PATH" bash "$WORK/prerm" remove > "$WORK/prerm.log" 2>&1
check "prerm remove succeeds" test "$?" = 0
check "prerm remove unregisters the policy-rc.d alternative" \
    bash -c '! PATH="$1/bin:$PATH" update-alternatives --query policy-rc.d > /dev/null 2>&1' _ "$WORK"
check "prerm remove leaves no dangling symlink" test ! -L "$WORK/usr-sbin/policy-rc.d"

finish
