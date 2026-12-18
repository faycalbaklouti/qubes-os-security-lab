#!/bin/bash
# Semantics of load-keys against a real ssh-agent, as an unprivileged user (run via runuser -u nobody or similar).
# usage: sem.sh <path to load-keys>
set -u
LK=$(readlink -f "$1")
W=$(mktemp -d)
trap 'rm -rf "$W"; [ -n "${AGENT_PID:-}" ] && kill $AGENT_PID 2>/dev/null' EXIT
export SSH_AUTH_SOCK=$W/agent.sock
ssh-agent -D -a "$SSH_AUTH_SOCK" >/dev/null 2>&1 &
AGENT_PID=$!
for i in $(seq 40); do [ -S "$SSH_AUTH_SOCK" ] && break; sleep 0.1; done
K=$W/keys; mkdir -m 700 "$K"
for n in a_confirm b_plain c_life; do ssh-keygen -q -t ed25519 -N '' -C "$n" -f "$K/$n"; done
echo "whoami=$(id -un) python=$(python3 --version 2>&1) ssh-add=$(ssh -V 2>&1)"
run() { echo "\$ load-keys $*"; "$LK" "$@"; echo "(exit $?)"; echo "agent: $(ssh-add -l 2>&1 | awk '{print $3}' | tr '\n' ' ')"; ssh-add -D >/dev/null 2>&1; }

echo "### 1. no option files"; run "$K"
echo "### 2. readable option files: a_confirm -c, c_life -t 2"; echo -c > "$K/a_confirm.ssh-add-option"; echo "-t 2" > "$K/c_life.ssh-add-option"; "$LK" "$K"; echo "(exit $?)"; ssh-add -l | awk '{print $3}' | tr '\n' ' '; echo; sleep 3; echo "after 3 s: $(ssh-add -l 2>&1 | awk '{print $3}' | tr '\n' ' ')"; ssh-add -D >/dev/null 2>&1
echo "### 3. a_confirm option file mode 000 (default policy: stop)"; chmod 000 "$K/a_confirm.ssh-add-option"; run "$K"
echo "### 4. same, --ignore-errors"; run --ignore-errors "$K"
echo "### 5. dangling link"; rm -f "$K/a_confirm.ssh-add-option"; ln -s /nonexistent "$K/a_confirm.ssh-add-option"; run "$K"; run --ignore-errors "$K"
echo "### 6. link to a readable file"; rm -f "$K/a_confirm.ssh-add-option"; echo -c > "$W/opts"; ln -s "$W/opts" "$K/a_confirm.ssh-add-option"; run "$K"
echo "### 7. option file is a directory"; rm -f "$K/a_confirm.ssh-add-option"; mkdir "$K/a_confirm.ssh-add-option"; run "$K"; rmdir "$K/a_confirm.ssh-add-option"
echo "### 8. unreadable key candidate (mode 000) is skipped, a hidden file and a non-key file are skipped"; chmod 000 "$K/a_confirm"; echo hello > "$K/notes.txt"; cp "$K/b_plain" "$K/.b_hidden"; run "$K"; chmod 600 "$K/a_confirm"; rm -f "$K/notes.txt" "$K/.b_hidden"
echo "### 9. empty dir"; E=$W/empty; mkdir "$E"; run "$E"; run --ignore-errors "$E"
echo "### 10. missing dir"; run "$W/none"
echo "### 11. ssh-add failure (bad option) stops by default, continues with --ignore-errors"; rm -f "$K/a_confirm.ssh-add-option"; echo "--bogus" > "$K/a_confirm.ssh-add-option"; run "$K"; run --ignore-errors "$K"
echo "### 12. option file with non-UTF-8 bytes is passed through (ssh-add rejects it, exit status of ssh-add)"; printf -- '-c \xff\xfe\n' > "$K/a_confirm.ssh-add-option"; run --ignore-errors "$K"
echo "### 13. a key file named with a leading dash via --"; rm -f "$K/a_confirm.ssh-add-option"; cp "$K/b_plain" "$K/-dash"; cp "$K/b_plain.pub" "$K/-dash.pub"; run "$K"; rm -f "$K/-dash" "$K/-dash.pub"
echo "### 15. NUL byte in the option file: the CLI stops at that key, the service skips it (second key b_plain present)"; printf -- '-c\0\n' > "$K/a_confirm.ssh-add-option"; run "$K"; run --ignore-errors "$K"; rm -f "$K/a_confirm.ssh-add-option"
echo "### 14. --help"; "$LK" --help
