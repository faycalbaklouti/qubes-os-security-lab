#!/bin/bash
# Runs src/start-agent and the enroll command of src/split-ssh of
# qubes-app-linux-split-ssh against stand-ins for systemd, sudo and qubesdb.
#
# start-agent runs as root in the vault and prepares the key directory of the
# user. The user owns that directory and can replace it with a symlink, so
# root must not run anything on it that follows the link. start-agent gives
# the directory to the user and the group of the same name, so the group agent
# needs root, runuser and a user that has such a group (daemon on Debian), and
# says so when it skips.
#
# enroll copies a key to the identities directory of a new agent, loads it
# into a real ssh-agent, and asks whether the agent should start with the
# qube. ssh-add loads the certificate next to a key (key-cert.pub), so the
# certificate has to be in the directory too.
#
# usage: scripts.sh CHECKOUT [GROUP]
#   CHECKOUT is a checkout of qubes-app-linux-split-ssh. It is only read.
#   GROUP is one of
#     agent      the key directory of start-agent
#     enroll     split-ssh enroll
#     all        every group (default)
#
# The scripts are copied with /run/split-ssh and /rw/config moved into a
# temporary directory. Needs ssh-agent, ssh-add and ssh-keygen. Exit status:
# 0 if every case passes, 1 otherwise.

checkout="${1:?usage: $0 CHECKOUT [GROUP]}"
group="${2:-all}"
checkout="$(cd "$checkout" && pwd)"
tmp="$(cd "$(mktemp -d)" && pwd -P)" || exit 2
chmod 755 "$tmp"
agent_pid=
cleanup() {
    [[ -n "$agent_pid" ]] && kill "$agent_pid" 2> /dev/null
    rm -rf "$tmp"
}
trap cleanup EXIT

failures=0
check() {
    local name="$1" want="$2" got="$3"
    if [[ "$got" == "$want" ]]; then
        echo "PASS $name"
    else
        echo "FAIL $name: got \"$got\", want \"$want\""
        failures=$((failures + 1))
    fi
}
# owner_mode PATH: owner and mode of PATH
owner_mode() { stat -c '%U %a' -- "$1"; }

mkdir -p "$tmp/bin" "$tmp/run/split-ssh" "$tmp/rw/config"
chmod 755 "$tmp/bin"
for script in start-agent split-ssh; do
    sed -e "s#/run/split-ssh#$tmp/run/split-ssh#g" -e "s#/rw/config#$tmp/rw/config#g" \
        "$checkout/src/$script" > "$tmp/$script"
done
printf '#!/bin/sh\nexit 0\n' > "$tmp/bin/systemctl"
printf '#!/bin/sh\nexec "$@"\n' > "$tmp/bin/sudo"
printf '#!/bin/sh\nexit 0\n' > "$tmp/bin/sleep"
cat > "$tmp/bin/qubesdb-read" <<'EOF'
#!/bin/sh
echo "$FAKE_USER"
EOF
cat > "$tmp/bin/getent" <<'EOF'
#!/bin/sh
echo "$2:x:1:1::$FAKE_HOME:/bin/sh"
EOF
# an ssh-agent that creates its socket and ends, as the user it runs as
cat > "$tmp/bin/ssh-agent" <<'EOF'
#!/bin/sh
exec python3 -c 'import socket, sys; socket.socket(socket.AF_UNIX).bind(sys.argv[-1])' "$@"
EOF
printf '#!/bin/sh\nexit 0\n' > "$tmp/bin/ssh-add"
chmod 755 "$tmp"/bin/*

# run_agent NAME: start-agent for the agent main with the home $tmp/NAME
run_agent() {
    FAKE_USER="$vault_user" FAKE_HOME="$tmp/$1" PATH="$tmp/bin:$PATH" sh "$tmp/start-agent" main > "$tmp/$1.out" 2>&1
    rc=$?
}

# pick_user: a user other than root whose group has the same name
pick_user() {
    local name uid gid
    while IFS=: read -r name _ uid gid _; do
        if [[ "$uid" -gt 0 && "$(getent group "$gid" | cut -d: -f1)" == "$name" ]]; then
            echo "$name"
            return
        fi
    done <<< "$(getent passwd)"
}

group_agent() {
    vault_user="$(pick_user)"
    if [[ "$(id -u)" -ne 0 ]] || [[ -z "$vault_user" ]] || ! command -v runuser > /dev/null; then
        echo "SKIP agent: needs root, runuser and a user with a group of the same name"
        return
    fi

    mkdir -p "$tmp/home-link" "$tmp/victim"
    chown "$vault_user" "$tmp/home-link"
    chmod 755 "$tmp/victim"
    mkdir -p "$tmp/home-link/.ssh/identities.d"
    chown -R "$vault_user" "$tmp/home-link"
    ln -s "$tmp/victim" "$tmp/home-link/.ssh/identities.d/main"
    run_agent home-link
    check "a link to a directory of root: start-agent fails" "1" "$rc"
    check "a link to a directory of root: the directory keeps its owner and mode" "root 755" \
        "$(owner_mode "$tmp/victim")"

    mkdir -p "$tmp/home-new"
    chown "$vault_user" "$tmp/home-new"
    run_agent home-new
    check "a home without ~/.ssh: start-agent succeeds" "0" "$rc"
    check "a home without ~/.ssh: ~/.ssh belongs to the user" "$vault_user" \
        "$(stat -c %U "$tmp/home-new/.ssh")"
    check "a home without ~/.ssh: identities.d belongs to the user" "$vault_user" \
        "$(stat -c %U "$tmp/home-new/.ssh/identities.d")"
    check "a home without ~/.ssh: the key directory belongs to the user with mode 700" "$vault_user 700" \
        "$(owner_mode "$tmp/home-new/.ssh/identities.d/main")"
    check "a home without ~/.ssh: the agent socket exists" "yes" \
        "$([[ -S "$tmp/run/split-ssh/main.sock" ]] && echo yes || echo no)"
}

# run_enroll ANSWER [KEY]: enroll of the key KEY ($tmp/key/id by default) into a
# new agent main, with the answer ANSWER on stdin (-: closed stdin). The status
# is in $rc.
run_enroll() {
    local key="${2:-$tmp/key/id}"
    rm -rf "$tmp/ehome"
    mkdir -p "$tmp/ehome"
    : > "$tmp/rw/config/rc.local"
    SSH_AUTH_SOCK="$tmp/run/split-ssh/main.sock" ssh-add -D > /dev/null 2>&1
    if [[ "$1" == "-" ]]; then
        HOME="$tmp/ehome" PATH="$tmp/enroll-bin:$PATH" sh "$tmp/split-ssh" enroll main "$key" \
            < /dev/null > "$tmp/enroll.out" 2>&1
    else
        printf '%s\n' "$1" | HOME="$tmp/ehome" PATH="$tmp/enroll-bin:$PATH" sh "$tmp/split-ssh" enroll main "$key" \
            > "$tmp/enroll.out" 2>&1
    fi
    rc=$?
}

group_enroll() {
    local ssh_env
    mkdir -p "$tmp/enroll-bin" "$tmp/key"
    cp "$tmp/bin/systemctl" "$tmp/bin/sudo" "$tmp/bin/sleep" "$tmp/enroll-bin/"
    ssh-keygen -q -t ed25519 -N '' -f "$tmp/key/ca"
    ssh-keygen -q -t ed25519 -N '' -f "$tmp/key/id"
    ssh-keygen -q -t ed25519 -N '' -f "$tmp/key/plain"
    ssh-keygen -q -s "$tmp/key/ca" -I test -n user -V +1h "$tmp/key/id.pub"
    rm -f "$tmp/run/split-ssh/main.sock"
    ssh_env="$(ssh-agent -s -a "$tmp/run/split-ssh/main.sock")"
    agent_pid="$(sed -n 's/^SSH_AGENT_PID=\([0-9]*\);.*/\1/p' <<< "$ssh_env")"

    run_enroll y
    check "enroll with y: succeeds" "0" "$rc"
    check "enroll with y: the key is in the identities directory" "yes" \
        "$([[ -f "$tmp/ehome/.ssh/identities.d/main/id" ]] && echo yes || echo no)"
    check "enroll with y: the certificate is in the identities directory" "yes" \
        "$([[ -f "$tmp/ehome/.ssh/identities.d/main/id-cert.pub" ]] && echo yes || echo no)"
    check "enroll with y: the agent holds the key and its certificate" "2" \
        "$(SSH_AUTH_SOCK="$tmp/run/split-ssh/main.sock" ssh-add -L 2> /dev/null | wc -l | tr -d ' ')"
    check "enroll with y: rc.local starts the agent" "systemctl start split-ssh-agent@main.service" \
        "$(grep '^systemctl' "$tmp/rw/config/rc.local")"

    run_enroll y "$tmp/key/plain"
    check "enroll of a key without a certificate: succeeds" "0" "$rc"
    check "enroll of a key without a certificate: the key is in the identities directory" "yes" \
        "$([[ -f "$tmp/ehome/.ssh/identities.d/main/plain" ]] && echo yes || echo no)"
    check "enroll of a key without a certificate: only the key is in the identities directory" "plain " \
        "$(find "$tmp/ehome/.ssh/identities.d/main" -type f -printf '%f ')"
    check "enroll of a key without a certificate: the agent holds the key" "1" \
        "$(SSH_AUTH_SOCK="$tmp/run/split-ssh/main.sock" ssh-add -L 2> /dev/null | wc -l | tr -d ' ')"

    run_enroll n
    check "enroll with n: succeeds" "0" "$rc"
    check "enroll with n: rc.local stays empty" "" "$(cat "$tmp/rw/config/rc.local")"

    run_enroll -
    check "enroll at the end of input: succeeds" "0" "$rc"
    check "enroll at the end of input: rc.local stays empty" "" "$(cat "$tmp/rw/config/rc.local")"
    check "enroll at the end of input: the agent holds the key" "yes" \
        "$([[ "$(SSH_AUTH_SOCK="$tmp/run/split-ssh/main.sock" ssh-add -L 2> /dev/null | wc -l)" -ge 1 ]] && echo yes || echo no)"
}

case "$group" in
    agent | enroll) "group_$group" ;;
    all) group_agent; group_enroll ;;
    *) echo "unknown group: $group"; exit 2 ;;
esac

[[ "$failures" -eq 0 ]]
