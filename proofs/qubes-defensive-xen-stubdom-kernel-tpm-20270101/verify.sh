#!/usr/bin/env bash
# Rebuilds every patched tree from patches/ on the pinned base commits and
# checks it. The whole report goes to stdout and stderr:
#   REPOS_DIR=<dir with clones of the four repositories> bash verify.sh > verification.log 2>&1
# REPOS_DIR has no default and is never changed.
# The Xen 4.22.1 and QEMU 11.1.3 source tarballs are downloaded into DEPS_DIR
# (default: a directory below $TMPDIR) when they are not there yet. XEN_TARBALL
# and QEMU_TARBALL can name local copies; their checksums are checked too.
# Exit status: 0 all checks passed, 1 a check failed, 2 the setup failed.
set -u -o pipefail

OUT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
FAILS=0

die() { echo "setup error: $*" >&2; exit 2; }
ok() { echo "PASS: $*"; }
fail() { echo "FAIL: $*"; FAILS=$((FAILS + 1)); }

REPOS_DIR="${REPOS_DIR:-}"
[ -n "$REPOS_DIR" ] && [ -d "$REPOS_DIR" ] || die "set REPOS_DIR to a directory with repository clones"
REPOS_DIR=$(cd "$REPOS_DIR" && pwd)
for tool in git python3 gcc shellcheck patch dash busybox curl tar xz awk sha256sum; do
    command -v "$tool" > /dev/null || die "missing tool: $tool"
done

SCR=$(mktemp -d) || die "mktemp failed"
trap 'rm -rf "$SCR"' EXIT
DEPS_DIR="${DEPS_DIR:-${TMPDIR:-/tmp}/bundle-verify-deps-w52}"
mkdir -p "$DEPS_DIR" || die "cannot create DEPS_DIR"

AUTHOR_NAME=faycalbaklouti
AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
export GIT_COMMITTER_NAME=$AUTHOR_NAME GIT_COMMITTER_EMAIL=$AUTHOR_EMAIL

REPOS=(qubes-vmm-xen qubes-vmm-xen-stubdom-linux qubes-linux-kernel qubes-trousers-changer)

XEN_SHA256=f0ce885ae3f35a80f954998da8a11704182dcffc4299cf6e46cc7e87ba4b5caf
QEMU_SHA256=5a8289c7940dc77d3873c81a6c29ba3afe1446fc9d36e77fa1658cdbecb84b22

fetch_tarball() { # var-name file url sha256
    local path="${!1:-$DEPS_DIR/$2}"
    if [ ! -f "$path" ]; then
        curl -sSfL -o "$path.part" "$3" || die "cannot download $3"
        mv "$path.part" "$path"
    fi
    [ "$(sha256sum "$path" | cut -d' ' -f1)" = "$4" ] || die "checksum of $path differs from $4"
    printf -v "$1" %s "$path"
}
fetch_tarball XEN_TARBALL xen-4.22.1.tar.gz https://downloads.xenproject.org/release/xen/4.22.1/xen-4.22.1.tar.gz "$XEN_SHA256"
fetch_tarball QEMU_TARBALL qemu-11.1.3.tar.xz https://download.qemu.org/qemu-11.1.3.tar.xz "$QEMU_SHA256"

tjson() { # repo field
    python3 - "$OUT/trees.json" "$1" "$2" <<'PY' || die "cannot read trees.json"
import json, sys
path, repo, field = sys.argv[1:4]
for entry in json.load(open(path))["repositories"]:
    if entry["repo"] == "QubesOS/" + repo:
        value = entry[field]
        print("\n".join(p["file"] for p in value) if field == "patches" else value)
        break
else:
    sys.exit(1)
PY
}

echo "git: $(git --version)"
echo "python: $(python3 --version)"
echo "gcc: $(gcc --version | head -n 1)"
echo "shellcheck: $(shellcheck --version | sed -n 2p)"
echo "patch: $(patch --version | head -n 1)"
echo "dash: $(dpkg-query -W -f='${Version}' dash 2> /dev/null || echo unknown)"
echo "busybox: $(busybox 2>&1 | head -n 1)"
echo "xen tarball: xen-4.22.1.tar.gz $XEN_SHA256"
echo "qemu tarball: qemu-11.1.3.tar.xz $QEMU_SHA256"

# 1. Rebuild each tree from its patch series and compare with trees.json.
for r in "${REPOS[@]}"; do
    base=$(tjson "$r" base)
    [ -d "$REPOS_DIR/$r/.git" ] || die "missing clone: $r"
    git -C "$REPOS_DIR/$r" cat-file -e "$base^{commit}" 2> /dev/null \
        || die "$r: base commit $base is not in the clone"
    git clone -q --no-checkout --shared "$REPOS_DIR/$r" "$SCR/$r" || die "clone $r"
    git -C "$SCR/$r" checkout -q --detach "$base" || die "checkout $r"
    patches=()
    while read -r f; do patches+=( "$OUT/$f" ); done < <(tjson "$r" patches)
    if ! git -C "$SCR/$r" am -q --committer-date-is-author-date \
            "${patches[@]}" > "$SCR/am.out" 2>&1; then
        cat "$SCR/am.out"
        fail "$r: patch series does not apply to $base"
        continue
    fi
    head=$(git -C "$SCR/$r" rev-parse HEAD)
    tree=$(git -C "$SCR/$r" rev-parse 'HEAD^{tree}')
    if [ "$head" = "$(tjson "$r" head)" ] && [ "$tree" = "$(tjson "$r" tree)" ]; then
        ok "$r: rebuilt commit $head, tree $tree"
    else
        fail "$r: rebuilt $head / $tree differs from trees.json"
    fi
    bad=0
    i=0
    while read -r f; do
        i=$((i + 1))
        want=$(python3 -c '
import json, sys
for e in json.load(open(sys.argv[1]))["repositories"]:
    if e["repo"] == "QubesOS/" + sys.argv[2]:
        print([p["sha256"] for p in e["patches"]][int(sys.argv[3]) - 1])
' "$OUT/trees.json" "$r" "$i")
        have=$(sha256sum "$OUT/$f" | cut -d' ' -f1)
        [ "$want" = "$have" ] || bad=$((bad + 1))
    done < <(tjson "$r" patches)
    if [ "$bad" -eq 0 ]; then
        ok "$r: every patch file matches its recorded checksum"
    else
        fail "$r: $bad patch files differ from the checksums in trees.json"
    fi
    fpdir=$SCR/fp-$r
    git -C "$SCR/$r" format-patch -q --no-signature --zero-commit -o "$fpdir" "$base..HEAD"
    if diff -r "$fpdir" "$OUT/patches/$r" > /dev/null; then
        ok "$r: patch files equal format-patch of the rebuilt commits"
    else
        fail "$r: patch files differ from format-patch of the rebuilt commits"
    fi
done

# 2. Commit hygiene: identity, equal dates, no trailers, clean whitespace.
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
    rc=0
    git -C "$d" diff --check "$base" HEAD > /dev/null || rc=$?
    if [ "$rc" -eq 0 ]; then ok "$r: git diff --check rc=0"; else fail "$r: git diff --check rc=$rc"; fi
done

# 3. Source trees for the checks of the downstream patch files.
XEN_PRISTINE=$SCR/xen-pristine
mkdir -p "$XEN_PRISTINE"
tar xzf "$XEN_TARBALL" -C "$XEN_PRISTINE" --strip-components=1 || die "cannot unpack the Xen tarball"

qemu_files() { # checkout ; prints the existing files the QEMU series changes
    local d=$1 p
    while read -r p; do
        case "$p" in seabios* | power*) continue ;; esac
        grep -h '^--- a/' "$d/qemu/patches/$p" | sed 's#^--- a/##; s#[[:space:]].*##' | sed 's#\.orig$##'
    done < "$d/qemu/patches/series" | sort -u
}
QEMU_PRISTINE=$SCR/qemu-pristine
mkdir -p "$QEMU_PRISTINE"
mapfile -t QEMU_MEMBERS < <(qemu_files "$SCR/qubes-vmm-xen-stubdom-linux" | sed 's#^#qemu-11.1.3/#')
QEMU_MEMBERS+=(qemu-11.1.3/system/memory.c qemu-11.1.3/qom/object.c)
tar xf "$QEMU_TARBALL" -C "$QEMU_PRISTINE" --strip-components=1 "${QEMU_MEMBERS[@]}" \
    || die "cannot unpack the QEMU sources"

xen_tree() { # checkout key ; builds $SCR/xen-<key> once: Xen with the queue applied, no fuzz
    local dir=$1 key=$2 t=$SCR/xen-$2 p
    [ -d "$t" ] && return 0
    cp -a "$XEN_PRISTINE" "$t"
    while read -r p; do
        patch -d "$t" -p1 --fuzz=0 -s --no-backup-if-mismatch < "$dir/$p" > "$SCR/xen-apply.out" 2>&1 \
            || { cat "$SCR/xen-apply.out"; rm -rf "$t"; die "Xen patch $p does not apply without fuzz in $key"; }
    done < <(awk '/^Patch[0-9]+:/ { print $2 }' "$dir/xen.spec.in")
}

# 4. Three arms for every fix: red without it, green with it, red when reverted.
# Exit status of a check: 0 it passes, 1 it fails, 2 or more it could not run:
# that ends the script.
run_check() { # case-id checkout key scenario ; output goes to $SCR/run.out
    local id=$1 dir=$2 key=$3 scn=$4 h=$OUT/harnesses
    case "$id" in
    cpufreq)
        xen_tree "$dir" "$key" && bash "$h/cpufreq_select.sh" "$SCR/xen-$key" "$scn" ;;
    gen)
        bash "$h/gen_libpath.sh" "$dir/rootfs/gen" "$scn" ;;
    init)
        bash "$h/init_pa_wait.sh" "$dir/rootfs/init" "$scn" ;;
    igd)
        bash "$h/igd_rom_error.sh" "$dir/qemu/patches/0016-IGD-fix-undefined-behaviour.patch" "$QEMU_PRISTINE" ;;
    migrate)
        bash "$h/trousers_migrate.sh" "$dir/sbin/trousers_changer_migrate" "$scn" ;;
    fedora_gfc)
        bash "$h/fedora_branch.sh" "$dir/get-fedora-latest-config" 50 ;;
    fedora_us)
        bash "$h/fedora_branch.sh" "$dir/update-sources" 50 ;;
    *)
        die "unknown check $id" ;;
    esac > "$SCR/run.out" 2>&1
}

# check-id|repo|subject of the fix commit|scenarios, each name:red (fails without the fix) or name:green
CASES=(
"cpufreq|qubes-vmm-xen|Fall back to the xen cpufreq driver without HWP|intel_hwp:green intel_no_hwp:red amd:red"
"gen|qubes-vmm-xen-stubdom-linux|rootfs: skip empty LD_LIBRARY_PATH entries in gen|with_empty_entry:red without_empty_entry:green"
"init|qubes-vmm-xen-stubdom-linux|rootfs: stop waiting for PulseAudio forever|dead_pulseaudio_dash:red dead_pulseaudio_bash:red dead_pulseaudio_busybox:red slow_pulseaudio_dash:green slow_pulseaudio_bash:green slow_pulseaudio_busybox:green"
"igd|qubes-vmm-xen-stubdom-linux|qemu: unparent the ROM region on a failed host ROM read|rom_read_error:red"
"migrate|qubes-trousers-changer|Resume an interrupted TPM state migration|fresh:green interrupted:red migrated:green"
"fedora_gfc|qubes-linux-kernel|Find the newest Fedora release when it ends in 0|get-fedora-latest-config:red"
"fedora_us|qubes-linux-kernel|Find the newest Fedora release when it ends in 0|update-sources:red"
)

# arm: "green" every scenario passes; "red": a red scenario fails with status 1
# and a green one passes.
run_arm() { # case-id repo checkout key arm label scenarios
    local id=$1 repo=$2 dir=$3 key=$4 arm=$5 label=$6 scenarios=$7 item name want rc bad=0
    for item in $scenarios; do
        name=${item%%:*}
        want=${item##*:}
        [ "$arm" = green ] && want=green
        rc=0
        run_check "$id" "$dir" "$key" "$name" || rc=$?
        if [ "$rc" -ge 2 ]; then
            tail -n 20 "$SCR/run.out"
            die "$repo: $label ($id/$name): check could not run in arm $arm (rc=$rc)"
        fi
        if { [ "$want" = green ] && [ "$rc" -ne 0 ]; } || { [ "$want" = red ] && [ "$rc" -ne 1 ]; }; then
            tail -n 5 "$SCR/run.out"
            bad=$((bad + 1))
        fi
    done
    return "$bad"
}

for c in "${CASES[@]}"; do
    IFS='|' read -r id repo subject scenarios <<< "$c"
    d=$SCR/$repo
    base=$(tjson "$repo" base)
    fix=$(git -C "$d" log --format='%H%x09%s' "$base..HEAD" \
        | awk -F'\t' -v s="$subject" '$2 == s { print $1 }' | sed -n '1p')
    if [ -z "$fix" ]; then fail "$repo: no commit titled '$subject'"; continue; fi
    head=$(git -C "$d" rev-parse HEAD)

    if run_arm "$id" "$repo" "$d" "head-$id" green "$subject" "$scenarios"; then
        ok "$repo: '$subject' ($id): every scenario passes with the fix"
    else
        fail "$repo: '$subject' ($id): a scenario fails with the fix"
    fi

    wt=$SCR/wt-a-$id
    git -C "$d" worktree add -q --detach "$wt" "$fix~1" || die "worktree for $repo"
    if run_arm "$id" "$repo" "$wt" "base-$id" red "$subject" "$scenarios"; then
        ok "$repo: '$subject' ($id): the red scenarios fail on the base, the others pass"
    else
        fail "$repo: '$subject' ($id): the base does not behave as expected"
    fi
    git -C "$d" worktree remove --force "$wt"

    wt=$SCR/wt-c-$id
    git -C "$d" worktree add -q --detach "$wt" "$head" || die "worktree for $repo"
    if ! git -C "$wt" revert --no-commit "$fix" > /dev/null 2>&1; then
        fail "$repo: '$subject' ($id): cannot revert the fix"
    elif run_arm "$id" "$repo" "$wt" "rev-$id" red "$subject" "$scenarios"; then
        ok "$repo: '$subject' ($id): the red scenarios fail with the fix reverted"
    else
        fail "$repo: '$subject' ($id): the reverted tree does not behave as expected"
    fi
    git -C "$d" worktree remove --force "$wt"
done

# 5. The edited downstream patch files: hunk counts, GNU patch without fuzz on
# the pristine sources, and the whole queues.
f=1016-cpufreq-enable-HWP-by-default.patch
if bash "$OUT/harnesses/check_patch_hunks.sh" "$SCR/qubes-vmm-xen/$f"; then
    ok "qubes-vmm-xen: $f has consistent hunks with balanced context"
else
    fail "qubes-vmm-xen: $f has inconsistent hunks"
fi
if patch -d "$XEN_PRISTINE" -p1 --fuzz=0 --dry-run < "$SCR/qubes-vmm-xen/$f" > "$SCR/dry.out" 2>&1; then
    ok "qubes-vmm-xen: patch --dry-run -p1 --fuzz=0 applies $f to Xen 4.22.1"
else
    cat "$SCR/dry.out"; fail "qubes-vmm-xen: $f does not apply to Xen 4.22.1 without fuzz"
fi
xen_tree "$SCR/qubes-vmm-xen" head-queue
ok "qubes-vmm-xen: the whole patch queue applies to Xen 4.22.1 without fuzz"

f=qemu/patches/0016-IGD-fix-undefined-behaviour.patch
if bash "$OUT/harnesses/check_patch_hunks.sh" "$SCR/qubes-vmm-xen-stubdom-linux/$f"; then
    ok "qubes-vmm-xen-stubdom-linux: $f has consistent hunks with balanced context"
else
    fail "qubes-vmm-xen-stubdom-linux: $f has inconsistent hunks"
fi
if patch -d "$QEMU_PRISTINE" -p1 --fuzz=0 --dry-run < "$SCR/qubes-vmm-xen-stubdom-linux/$f" > "$SCR/dry.out" 2>&1; then
    ok "qubes-vmm-xen-stubdom-linux: patch --dry-run -p1 --fuzz=0 applies $f to QEMU 11.1.3"
else
    cat "$SCR/dry.out"; fail "qubes-vmm-xen-stubdom-linux: $f does not apply to QEMU 11.1.3 without fuzz"
fi
qemu_series_fails() { # checkout ; applies the QEMU series as quilt does (default fuzz); prints failures
    local d=$1 t=$SCR/qemu-series p
    rm -rf "$t"
    cp -a "$QEMU_PRISTINE" "$t"
    while read -r p; do
        case "$p" in seabios* | power*) continue ;; esac
        patch -d "$t" -p1 -s -f --no-backup-if-mismatch < "$d/qemu/patches/$p" > /dev/null 2>&1 || echo "$p"
    done < "$d/qemu/patches/series"
    rm -rf "$t"
    return 0
}
if [ -z "$(qemu_series_fails "$SCR/qubes-vmm-xen-stubdom-linux")" ]; then
    ok "qubes-vmm-xen-stubdom-linux: the whole QEMU patch series applies to QEMU 11.1.3 as quilt applies it"
else
    fail "qubes-vmm-xen-stubdom-linux: part of the QEMU patch series does not apply: $(qemu_series_fails "$SCR/qubes-vmm-xen-stubdom-linux" | tr '\n' ' ')"
fi

# 6. Shell checks: syntax, and no more ShellCheck messages than on the base.
sc_count() { # shell file
    shellcheck -s "$1" -f gcc "$2" 2> /dev/null | wc -l
}
SHELL_FILES=(
"qubes-vmm-xen-stubdom-linux|rootfs/gen|bash"
"qubes-vmm-xen-stubdom-linux|rootfs/init|sh"
"qubes-trousers-changer|sbin/trousers_changer_migrate|sh"
"qubes-linux-kernel|get-fedora-latest-config|bash"
"qubes-linux-kernel|update-sources|bash"
)
for c in "${SHELL_FILES[@]}"; do
    IFS='|' read -r repo file sh_kind <<< "$c"
    base=$(tjson "$repo" base)
    d=$SCR/$repo
    if "$sh_kind" -n "$d/$file" 2> "$SCR/syntax.out"; then
        ok "$repo: $file passes $sh_kind -n"
    else
        cat "$SCR/syntax.out"; fail "$repo: $file fails $sh_kind -n"
    fi
    git -C "$d" show "$base:$file" > "$SCR/base-file"
    before=$(sc_count "$sh_kind" "$SCR/base-file")
    after=$(sc_count "$sh_kind" "$d/$file")
    if [ "$after" -le "$before" ]; then
        ok "$repo: $file has $after ShellCheck messages, $before on the base"
    else
        fail "$repo: $file has $after ShellCheck messages, $before on the base"
    fi
done

if [ "$FAILS" -eq 0 ]; then
    echo "ALL CHECKS PASSED"
else
    echo "$FAILS checks failed"
    exit 1
fi
