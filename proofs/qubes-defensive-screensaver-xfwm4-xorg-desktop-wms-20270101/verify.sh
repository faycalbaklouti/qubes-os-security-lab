#!/usr/bin/env bash
# Rebuilds every patched tree from patches/ on the pinned base commits and
# checks it. Usage (stdout and stderr carry the whole report):
#   REPOS_DIR=<dir holding clones of the repositories> bash verify.sh > verification.log 2>&1
# REPOS_DIR is required. Exit status: 0 all checks passed, 1 a check failed,
# 2 setup or compile error (including a tool or harness that exits with 2 or more).
# Network access is needed only to download the upstream xfce4-screensaver
# tarball when it is not in SRC_CACHE yet. Build dependencies of the
# screensaver harnesses: gcc, make, pkg-config and the -dev packages of GTK 3,
# dbus-glib, libxfce4ui, libxfconf, libxklavier, libwnck, garcon, libxss, PAM
# and systemd; run-time tools: Xvfb, xauth, xdpyinfo, dbus-run-session.
set -u -o pipefail

OUT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
SRC_CACHE="${SRC_CACHE:-${TMPDIR:-/tmp}/qubes-bundle-src-cache}"
STYLE_CHECK="${STYLE_CHECK:-$HOME/.omo/agent/skills/qubes-description-quality/tools/style-check}"
FAILS=0

die() { echo "setup error: $*" >&2; exit 2; }
ok() { echo "PASS: $*"; }
fail() { echo "FAIL: $*"; FAILS=$((FAILS + 1)); }

[ -n "${REPOS_DIR:-}" ] || die "REPOS_DIR is not set"
[ -d "$REPOS_DIR" ] || die "REPOS_DIR is not a directory"
REPOS_DIR=$(cd "$REPOS_DIR" && pwd)
for tool in git python3 patch gcc make pkg-config curl sha512sum sha256sum \
            Xvfb xauth xdpyinfo mcookie dbus-run-session xvfb-run; do
    command -v "$tool" > /dev/null || die "missing tool: $tool"
done

SCR=$(mktemp -d) || die "mktemp failed"
trap 'rm -rf "$SCR"' EXIT
mkdir -p "$SRC_CACHE" || die "cannot create $SRC_CACHE"

AUTHOR_NAME=faycalbaklouti
AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
export GIT_COMMITTER_NAME=$AUTHOR_NAME GIT_COMMITTER_EMAIL=$AUTHOR_EMAIL

REPOS=(qubes-xfce4-screensaver qubes-xorg-x11-server qubes-desktop-linux-xfce4)

tjson() { # repo field  (patches are printed one per line)
    python3 - "$OUT/trees.json" "$1" "$2" <<'PY' || die "cannot read trees.json"
import json, sys
path, repo, field = sys.argv[1:4]
for entry in json.load(open(path))["repositories"]:
    if entry["repo"] == "QubesOS/" + repo:
        value = entry[field]
        if field == "patches":
            for p in value:
                print(p["file"] + " " + p["sha256"])
        else:
            print(value)
        break
else:
    sys.exit(1)
PY
}

echo "git: $(git --version)"
echo "gcc: $(gcc --version | sed -n 1p)"
echo "patch: $(patch --version | sed -n 1p)"
echo "pkg-config gtk+-3.0: $(pkg-config --modversion gtk+-3.0)"

# 1. Rebuild each tree from its patches and compare with trees.json.
for r in "${REPOS[@]}"; do
    base=$(tjson "$r" base)
    [ -d "$REPOS_DIR/$r/.git" ] || die "missing clone: $r"
    git -C "$REPOS_DIR/$r" cat-file -e "$base^{commit}" 2> /dev/null \
        || die "$r: base commit $base is not in the clone"
    git clone -q --no-checkout --shared "$REPOS_DIR/$r" "$SCR/$r" || die "clone $r"
    git -C "$SCR/$r" checkout -q --detach "$base" || die "checkout $r"
    files=()
    while read -r file sum; do
        files+=("$OUT/$file")
        if [ "$(sha256sum "$OUT/$file" | cut -d' ' -f1)" = "$sum" ]; then
            ok "$r: $(basename "$file") matches its recorded checksum"
        else
            fail "$r: $(basename "$file") differs from its recorded checksum"
        fi
    done < <(tjson "$r" patches)
    if ! git -C "$SCR/$r" am -q --committer-date-is-author-date "${files[@]}" > "$SCR/am.out" 2>&1; then
        cat "$SCR/am.out"
        fail "$r: patches do not apply to $base"
        continue
    fi
    head=$(git -C "$SCR/$r" rev-parse HEAD)
    tree=$(git -C "$SCR/$r" rev-parse 'HEAD^{tree}')
    if [ "$head" = "$(tjson "$r" head)" ] && [ "$tree" = "$(tjson "$r" tree)" ]; then
        ok "$r: rebuilt commit $head, tree $tree"
    else
        fail "$r: rebuilt $head / $tree differs from trees.json"
    fi
done

# 2. Commit hygiene: identity, equal dates, no trailers, clean whitespace,
#    and the style checks when the tool is installed.
for r in "${REPOS[@]}"; do
    base=$(tjson "$r" base)
    d=$SCR/$r
    bad=$(git -C "$d" log --format='%an|%ae|%cn|%ce|%ad|%cd' --date=raw "$base..HEAD" \
        | awk -F'|' -v n="$AUTHOR_NAME" -v e="$AUTHOR_EMAIL" \
            '!($1 == n && $2 == e && $3 == n && $4 == e && $5 == $6) { c++ } END { print c + 0 }')
    if [ "$bad" = 0 ]; then
        ok "$r: author and committer are $AUTHOR_NAME with equal dates on every commit"
    else
        fail "$r: $bad commits with a wrong identity or unequal dates"
    fi
    if git -C "$d" log --format=%B "$base..HEAD" | grep -qiE '^(Signed-off-by|Co-authored-by):'; then
        fail "$r: a commit message carries a Signed-off-by or Co-authored-by trailer"
    else
        ok "$r: no Signed-off-by or Co-authored-by trailers"
    fi
    git -C "$d" diff --check "$base" HEAD > /dev/null
    rc=$?
    if [ "$rc" -eq 0 ]; then ok "$r: git diff --check rc=0"; else fail "$r: git diff --check rc=$rc"; fi
    if [ -x "$STYLE_CHECK" ]; then
        for c in $(git -C "$d" rev-list --reverse "$base..HEAD"); do
            git -C "$d" log -1 --format=%B "$c" > "$SCR/msg"
            "$STYLE_CHECK" --kind commit-msg --repo "QubesOS/$r" "$SCR/msg" > "$SCR/sc.out" 2>&1
            rc=$?
            [ "$rc" -ge 2 ] && { cat "$SCR/sc.out"; die "style-check could not run on a commit message of $r"; }
            if [ "$rc" -eq 0 ]; then
                ok "$r: style-check commit-msg ($(git -C "$d" log -1 --format=%s "$c"))"
            else
                cat "$SCR/sc.out"; fail "$r: style-check commit-msg failed for $c"
            fi
        done
        "$STYLE_CHECK" --kind shape --repo "QubesOS/$r" --git "$d" --base "$base" > "$SCR/sc.out" 2>&1
        rc=$?
        [ "$rc" -ge 2 ] && { cat "$SCR/sc.out"; die "style-check could not run on the shape of $r"; }
        if [ "$rc" -eq 0 ]; then
            ok "$r: style-check shape"
        else
            cat "$SCR/sc.out"; fail "$r: style-check shape failed"
        fi
    else
        echo "SKIP: style-check not installed at $STYLE_CHECK"
    fi
done

# expect_red/expect_green run a harness: red means exit status 1 with at least
# one FAIL line, green means exit status 0 with no FAIL line; any other status
# is a setup problem and stops the run.
run_harness() { # log-file, command...
    local log=$1; shift
    "$@" > "$log" 2>&1
    return $?
}
expect_red() { # description, command...
    local desc=$1; shift
    run_harness "$SCR/h.out" "$@"; local rc=$?
    [ "$rc" -ge 2 ] && { cat "$SCR/h.out"; die "$desc: harness could not run"; }
    grep -E '^(PASS|FAIL|screen)' "$SCR/h.out" | sed 's/^/    | /'
    if [ "$rc" -eq 1 ] && grep -q '^FAIL' "$SCR/h.out"; then ok "$desc: fails before the fix"
    else fail "$desc: expected a failure before the fix, exit status $rc"; fi
}
expect_green() { # description, command...
    local desc=$1; shift
    run_harness "$SCR/h.out" "$@"; local rc=$?
    [ "$rc" -ge 2 ] && { cat "$SCR/h.out"; die "$desc: harness could not run"; }
    grep -E '^(PASS|FAIL|screen)' "$SCR/h.out" | sed 's/^/    | /'
    if [ "$rc" -eq 0 ] && ! grep -q '^FAIL' "$SCR/h.out"; then ok "$desc: passes after the fix"
    else fail "$desc: expected success after the fix, exit status $rc"; fi
}

# 3. xfce4-screensaver: apply the spec's patch list to the upstream tarball,
#    build it and run the harnesses before and after the fixes.
SS_TARBALL=xfce4-screensaver-4.18.4.tar.bz2
SS_URL=https://archive.xfce.org/src/apps/xfce4-screensaver/4.18/$SS_TARBALL
if [ ! -s "$SRC_CACHE/$SS_TARBALL" ]; then
    curl -sfL -o "$SRC_CACHE/$SS_TARBALL" "$SS_URL" || die "cannot download $SS_URL"
fi
want=$(git -C "$REPOS_DIR/qubes-xfce4-screensaver" show "$(tjson qubes-xfce4-screensaver base):$SS_TARBALL.sha512" | cut -d' ' -f1)
have=$(sha512sum "$SRC_CACHE/$SS_TARBALL" | cut -d' ' -f1)
[ "$want" = "$have" ] || die "$SS_TARBALL does not match the pinned sha512"
ok "upstream $SS_TARBALL matches the pinned sha512"

build_screensaver() { # destination, repository directory
    local dest=$1 repo=$2 spec p n
    spec=$repo/xfce4-screensaver.spec.in
    mkdir -p "$dest" && tar -xjf "$SRC_CACHE/$SS_TARBALL" -C "$dest" --strip-components=1 \
        || die "cannot unpack $SS_TARBALL"
    n=0
    for p in $(sed -n 's/^Patch[0-9]*:[[:space:]]*//p' "$spec"); do
        n=$((n + 1))
        (cd "$dest" && patch -p1 --fuzz=0 --dry-run -s < "$repo/$p" > /dev/null 2>&1) \
            || { fail "$p does not apply cleanly (fuzz 0) to $SS_TARBALL"; return 1; }
        (cd "$dest" && patch -p1 --fuzz=0 -s < "$repo/$p") || die "cannot apply $p"
    done
    echo "applied $n patches from $(basename "$spec") to $SS_TARBALL"
    (cd "$dest" && ./configure --with-systemd --enable-pam --enable-locking > "$SCR/configure.log" 2>&1) \
        || { tail -20 "$SCR/configure.log"; die "configure failed in $dest"; }
    make -C "$dest" -j"$(nproc)" > "$SCR/make.log" 2>&1 \
        || { tail -20 "$SCR/make.log"; die "build failed in $dest"; }
}

BASE_SS=$SCR/ss-base-repo
mkdir -p "$BASE_SS"
git -C "$REPOS_DIR/qubes-xfce4-screensaver" archive "$(tjson qubes-xfce4-screensaver base)" | tar -x -C "$BASE_SS"
if build_screensaver "$SCR/ss-pre" "$BASE_SS" && build_screensaver "$SCR/ss-post" "$SCR/qubes-xfce4-screensaver"; then
    ok "every spec patch applies with fuzz 0, before and after; both trees build"
    H=$OUT/harnesses/screensaver
    "$H/build-test.sh" "$SCR/ss-pre" "$H/test-listener.c" "$SCR/listener-pre" gs-listener-dbus.o > "$SCR/b.log" 2>&1 \
        || { cat "$SCR/b.log"; die "cannot compile test-listener against the base tree"; }
    "$H/build-test.sh" "$SCR/ss-post" "$H/test-listener.c" "$SCR/listener-post" gs-listener-dbus.o > "$SCR/b.log" 2>&1 \
        || { cat "$SCR/b.log"; die "cannot compile test-listener against the patched tree"; }
    "$H/build-test.sh" "$SCR/ss-pre" "$H/test-manager.c" "$SCR/manager-pre" gs-manager.o > "$SCR/b.log" 2>&1 \
        || { cat "$SCR/b.log"; die "cannot compile test-manager against the base tree"; }
    "$H/build-test.sh" "$SCR/ss-post" "$H/test-manager.c" "$SCR/manager-post" gs-manager.o > "$SCR/b.log" 2>&1 \
        || { cat "$SCR/b.log"; die "cannot compile test-manager against the patched tree"; }

    # The listener needs a session bus and, as the system bus, a bus without logind.
    listener() { dbus-run-session -- sh -c 'DBUS_SYSTEM_BUS_ADDRESS=$DBUS_SESSION_BUS_ADDRESS exec "$0"' "$1"; }
    expect_red "screensaver listener" listener "$SCR/listener-pre"
    expect_green "screensaver listener" listener "$SCR/listener-post"

    manager() { # binary, screen geometry
        xvfb-run -a -s "-screen 0 $2x24" dbus-run-session -- "$1"
    }
    for geometry in 11520x2160 4000x6000; do
        expect_red "screensaver overlay on a $geometry screen" manager "$SCR/manager-pre" "$geometry"
        expect_green "screensaver overlay on a $geometry screen" manager "$SCR/manager-post" "$geometry"
    done
    # A screen smaller than the overlay must leave it alone, before and after.
    expect_green "screensaver overlay on a 1024x768 screen (unchanged behavior, base)" manager "$SCR/manager-pre" 1024x768
    expect_green "screensaver overlay on a 1024x768 screen (unchanged behavior)" manager "$SCR/manager-post" 1024x768
fi

# 4. xvfb-run: the display must require the cookie.
X=qubes-xorg-x11-server
git -C "$REPOS_DIR/$X" show "$(tjson $X base):xvfb-run.sh" > "$SCR/xvfb-run-base.sh"
sh -n "$SCR/xvfb-run-base.sh" && sh -n "$SCR/qubes-xorg-x11-server/xvfb-run.sh" \
    || die "xvfb-run.sh has a syntax error"
expect_red "xvfb-run" sh "$OUT/harnesses/xvfb-run/test-xvfb-run.sh" "$SCR/xvfb-run-base.sh"
expect_green "xvfb-run" sh "$OUT/harnesses/xvfb-run/test-xvfb-run.sh" "$SCR/$X/xvfb-run.sh"
if [ "$(sha512sum "$SCR/$X/xvfb-run.sh" | cut -d' ' -f1)" = "$(tr -d '\n' < "$SCR/$X/xvfb-run.sh.sha512")" ]; then
    ok "xvfb-run.sh.sha512 matches the edited script"
else
    fail "xvfb-run.sh.sha512 does not match the edited script"
fi

# 5. xfce4-settings-qubes: %postun on removal.
E=qubes-desktop-linux-xfce4
git -C "$REPOS_DIR/$E" show "$(tjson $E base):xfce4-settings-qubes.spec.in" > "$SCR/xfce4-base.spec.in"
expect_red "xfce4-settings-qubes %postun" sh "$OUT/harnesses/xfce4-spec/test-postun.sh" "$SCR/xfce4-base.spec.in"
expect_green "xfce4-settings-qubes %postun" sh "$OUT/harnesses/xfce4-spec/test-postun.sh" "$SCR/$E/xfce4-settings-qubes.spec.in"

if [ "$FAILS" -ne 0 ]; then
    echo "$FAILS check(s) failed"
    exit 1
fi
echo "ALL CHECKS PASSED"
