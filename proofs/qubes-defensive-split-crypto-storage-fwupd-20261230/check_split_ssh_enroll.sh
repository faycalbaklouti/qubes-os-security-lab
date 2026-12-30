#!/bin/sh
# Runs "split-ssh enroll" from a checkout with a real ssh-agent in a private
# mount namespace and checks that the key directory is 0700 and that the key's
# .ssh-add-option file is copied and applied by the agent.
#
# Usage: check_split_ssh_enroll.sh PATH-TO-split-ssh
# Exit status 0 only when every check passes.
# Needs: unshare with user namespaces, ssh-agent, ssh-add, ssh-keygen.
set -eu

[ $# -eq 1 ] || { echo "usage: $0 PATH-TO-split-ssh" >&2; exit 2; }
SPLIT_SSH="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
# shellcheck disable=SC2016
exec unshare --user --map-root-user --mount sh -eu -c '
    split_ssh="$1"
    work="$(mktemp -d)"
    mount -t tmpfs tmpfs /run
    mkdir -p /run/split-ssh "$work/bin" "$work/home"
    export HOME="$work/home"
    trap "kill \$(cat \"$work/pid\" 2> /dev/null) 2> /dev/null || true; rm -rf \"$work\"" EXIT

    # "sudo" runs its command. "systemctl start split-ssh-agent@NAME.service"
    # starts a real ssh-agent on the socket that split-ssh waits for.
    cat > "$work/bin/sudo" <<EOF
#!/bin/sh
exec "\$@"
EOF
    cat > "$work/bin/systemctl" <<EOF
#!/bin/sh
agent="\${2#split-ssh-agent@}"
agent="\${agent%.service}"
ssh-agent -D -a "/run/split-ssh/\$agent.sock" > /dev/null &
echo \$! > "$work/pid"
EOF
    chmod +x "$work/bin/sudo" "$work/bin/systemctl"
    export PATH="$work/bin:$PATH"

    key="$work/id_test"
    ssh-keygen -q -t ed25519 -N "" -C enroll-test -f "$key"
    echo -c > "$key.ssh-add-option"
    echo n | "$split_ssh" enroll enrolled "$key" > "$work/out" 2>&1 || {
        cat "$work/out"; echo "FAIL: enroll failed"; exit 1; }

    keydir="$HOME/.ssh/identities.d/enrolled"
    failures=0
    mode="$(stat -c %a "$keydir")"
    if [ "$mode" = 700 ]; then echo "ok: key directory mode is $mode"
    else echo "FAIL: key directory mode is $mode, want 700"; failures=$((failures + 1)); fi
    if cmp -s "$key.ssh-add-option" "$keydir/id_test.ssh-add-option"; then
        echo "ok: .ssh-add-option copied next to the key"
    else echo "FAIL: .ssh-add-option not copied"; failures=$((failures + 1)); fi
    # the key was loaded with -c, so without an askpass program the agent
    # refuses to sign with it
    if SSH_AUTH_SOCK=/run/split-ssh/enrolled.sock SSH_ASKPASS= SSH_ASKPASS_REQUIRE=never \
            ssh-add -T "$key.pub" > "$work/sign" 2>&1; then
        echo "FAIL: the agent signed without confirmation"; failures=$((failures + 1))
    else echo "ok: the agent refuses to sign without confirmation"; fi
    exit "$failures"
' sh "$SPLIT_SSH"
