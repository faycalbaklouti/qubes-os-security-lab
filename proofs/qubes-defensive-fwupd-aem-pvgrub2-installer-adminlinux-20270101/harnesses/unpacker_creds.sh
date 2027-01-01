#!/bin/bash
# Compiles prepare_creds_return_uid() from $TREE/dom0-updates/qfile-dom0-unpacker.c
# into a test program with mocked getpwnam(), getpwuid(), setgid(),
# initgroups() and setfsuid(), and runs it on several cases, each in a child
# process because the function calls exit(). The mocks change no credentials
# of the host. Exit 0 only if every case behaves as described in the comments
# of test.c.
set -u
TREE=${TREE:?}
T=$(mktemp -d) || exit 2
trap 'rm -rf "$T"' EXIT

awk '/^int prepare_creds_return_uid/ { f = 1 } /^int main/ { f = 0 } f' \
    "$TREE/dom0-updates/qfile-dom0-unpacker.c" > "$T/fn.c" || exit 2
[ -s "$T/fn.c" ] || { echo "cannot extract prepare_creds_return_uid"; exit 2; }

cat > "$T/test.c" <<'EOF'
#define _GNU_SOURCE
#include <errno.h>
#include <grp.h>
#include <pwd.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/fsuid.h>
#include <sys/wait.h>
#include <unistd.h>

/* one ordinary user and root; nothing else exists */
static struct passwd user = { "user", "x", 1000, 1000, "", "/home/user", "/bin/sh" };
static struct passwd root = { "root", "x", 0, 0, "", "/root", "/bin/sh" };
static int initgroups_result;

struct passwd *getpwnam(const char *name) {
    if (!strcmp(name, "user")) return &user;
    if (!strcmp(name, "root")) return &root;
    return NULL;
}
struct passwd *getpwuid(uid_t uid) {
    if (uid == 1000) return &user;
    if (uid == 0) return &root;
    return NULL;
}
int setgid(gid_t gid) { (void) gid; return 0; }
int initgroups(const char *name, gid_t gid) { (void) name; (void) gid; return initgroups_result; }
int setfsuid(uid_t uid) { (void) uid; return 0; }

#include "fn.c"

/* expect: the function returns want_uid (>= 0), or exits with status 1 (-1) */
static int check(const char *arg, int igroups, int want_uid, const char *what) {
    fflush(stdout);
    pid_t pid = fork();
    if (pid == 0) {
        initgroups_result = igroups;
        freopen("/dev/null", "w", stderr);
        int uid = prepare_creds_return_uid(arg);
        _exit(uid == want_uid ? 0 : 3);
    }
    int st;
    waitpid(pid, &st, 0);
    int ok = want_uid >= 0 ? (WIFEXITED(st) && WEXITSTATUS(st) == 0)
                           : (WIFEXITED(st) && WEXITSTATUS(st) == 1);
    printf("%s: %s\n", ok ? "ok" : "not ok", what);
    return !ok;
}

int main(void) {
    int bad = 0;
    bad += check("user", 0, 1000, "a known user name is used");
    bad += check("1000", 0, 1000, "a numeric UID is used");
    bad += check("user", -1, -1, "a failing initgroups() stops the program");
    return bad != 0;
}
EOF

gcc -Wall -Wextra -o "$T/test" "$T/test.c" 2> "$T/cc.err" \
    || { cat "$T/cc.err"; exit 2; }
"$T/test"
