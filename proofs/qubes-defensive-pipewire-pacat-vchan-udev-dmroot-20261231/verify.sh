#!/bin/bash
# Rebuilds every patched tree from the base commits, runs the harnesses on the
# base tree and on the patched tree, and checks the patches against the
# shell checks.  Needs QUBES_REPOS_DIR to point at a directory that holds
# clones of qubes-gui-agent-linux, qubes-gui-daemon, qubes-core-vchan-xen,
# qubes-linux-utils and qubes-core-qubesdb (headers only).
# Prints PASS or FAIL lines and exits non-zero if any check failed.

OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${QUBES_REPOS_DIR:?set QUBES_REPOS_DIR}"
export TMPDIR=/tmp
RUN="$(mktemp -d /tmp/verify-audio-vchan.XXXXXX)"
trap 'rm -rf -- "$RUN"' EXIT

export GIT_AUTHOR_NAME=faycalbaklouti
export GIT_AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
export GIT_COMMITTER_NAME=$GIT_AUTHOR_NAME
export GIT_COMMITTER_EMAIL=$GIT_AUTHOR_EMAIL
export GIT_CONFIG_GLOBAL=/dev/null
export GIT_CONFIG_SYSTEM=/dev/null
export ASAN_OPTIONS=detect_leaks=0
export UBSAN_OPTIONS=print_stacktrace=0

failures=0

result() {   # EXIT-STATUS MESSAGE
    if [ "$1" = 0 ]; then
        echo "PASS: $2"
    else
        echo "FAIL: $2"
        failures=$((failures + 1))
    fi
}

tree_field() {   # REPO FIELD
    awk -v repo="$1" -v field="$2" '
        $0 ~ "\"repo\": \"" repo "\"" { found = 1 }
        found && $0 ~ "\"" field "\":" { gsub(/[",]/, "", $2); print $2; exit }
    ' "$OUT/trees.json"
}

echo "gcc: $(gcc --version | head -n 1)"
echo "pipewire: $(pkg-config --modversion libpipewire-0.3)"
echo "libpulse: $(pkg-config --modversion libpulse)"
echo "shellcheck: $(shellcheck --version | sed -n 's/^version: //p')"
echo

# ---- rebuild the base and patched trees ----

TREES=$RUN/trees
mkdir -p "$TREES"
# shellcheck disable=SC2034  # read through indirect expansion below
SUBDIRS_qubes_gui_agent_linux="pipewire include"
# shellcheck disable=SC2034
SUBDIRS_qubes_gui_daemon="pulse"
# shellcheck disable=SC2034
SUBDIRS_qubes_core_vchan_xen="vchan"
# shellcheck disable=SC2034
SUBDIRS_qubes_linux_utils="udev"

for repo in qubes-gui-agent-linux qubes-gui-daemon qubes-core-vchan-xen qubes-linux-utils; do
    var=SUBDIRS_${repo//-/_}
    subdirs=${!var}
    base=$(tree_field "$repo" base_commit)
    clone=$RUN/clone-$repo
    git clone -q --no-hardlinks "$REPOS_DIR/$repo" "$clone"
    git -C "$clone" checkout -q "$base"
    [ "$(git -C "$clone" rev-parse 'HEAD^{tree}')" = "$(tree_field "$repo" base_tree)" ]
    result "$?" "$repo: base commit has the recorded tree"
    mkdir -p "$TREES/$repo/base" "$TREES/$repo/fix"
    # shellcheck disable=SC2086
    git -C "$clone" archive HEAD $subdirs | tar -x -C "$TREES/$repo/base"

    git -C "$clone" am -q "$OUT"/patches/"$repo"/*.patch
    result "$?" "$repo: the patches apply to the base commit"
    [ "$(git -C "$clone" rev-parse 'HEAD^{tree}')" = "$(tree_field "$repo" patched_tree)" ]
    result "$?" "$repo: the patched tree matches the recorded tree"
    # shellcheck disable=SC2086
    git -C "$clone" archive HEAD $subdirs | tar -x -C "$TREES/$repo/fix"

    n=$(find "$OUT/patches/$repo" -name '*.patch' | wc -l)
    git -C "$clone" revert --no-commit "HEAD~$n..HEAD" > /dev/null 2>&1
    git -C "$clone" diff --quiet "$base" --
    result "$?" "$repo: reverting the patches restores the base tree"
    git -C "$clone" revert --abort > /dev/null 2>&1
    git -C "$clone" reset -q --hard HEAD

    bad=$(git -C "$clone" log --format=%B "$base..HEAD" | grep -ci 'co-authored-by')
    [ "$bad" = 0 ]
    result "$?" "$repo: no Co-authored-by trailer"
    bad=$(git -C "$clone" log --format='%an <%ae>' "$base..HEAD" | sort -u)
    [ "$bad" = "$GIT_AUTHOR_NAME <$GIT_AUTHOR_EMAIL>" ]
    result "$?" "$repo: every patch is authored by $GIT_AUTHOR_NAME"
done
echo

# ---- harnesses ----

run_arm() {   # HARNESS-NAME ARM BUILD-FUNCTION EXPECT(pass|fail)
    local name=$1 arm=$2 build=$3 expect=$4
    local bin=$RUN/$name-$arm log=$RUN/$name-$arm.log
    if ! "$build" "$arm" "$bin" > "$RUN/$name-$arm.build" 2>&1; then
        result 1 "$name ($arm): the harness builds"
        sed "s#$RUN#<run>#g" "$RUN/$name-$arm.build" | head -n 20
        return
    fi
    (cd "$RUN" && "$bin" > "$log" 2> "$RUN/$name-$arm.err")
    local rc=$?
    if [ "$arm" = base ]; then
        grep '^PASS: \|^FAIL: ' "$log" | sed -e 's#^PASS: #    passes on base: #' -e 's#^FAIL: #    fails on base: #'
    else
        grep '^PASS: \|^FAIL: ' "$log" | sed 's#^#    #'
    fi
    local nfail
    nfail=$(grep -c '^FAIL: ' "$log")
    if [ "$expect" = pass ]; then
        [ "$rc" = 0 ] && [ "$nfail" = 0 ]
        result "$?" "$name ($arm): all checks pass"
    else
        grep '^FAIL: ' "$log" | sort > "$RUN/$name-$arm.fails"
        sort "$OUT/harnesses/$name/expected-base-failures.txt" > "$RUN/$name-$arm.want"
        [ "$rc" != 0 ] && cmp -s "$RUN/$name-$arm.fails" "$RUN/$name-$arm.want"
        result "$?" "$name ($arm): exactly the expected checks fail ($nfail)"
    fi
}

CFLAGS_COMMON=(-g -O1 -Wall -Wextra -Werror "-fsanitize=address,undefined"
               -fno-sanitize-recover=undefined)
VCHAN_INC="$TREES/qubes-core-vchan-xen/base/vchan"
QDB_INC="$REPOS_DIR/qubes-core-qubesdb/include"
read -r -a PW_CFLAGS <<< "$(pkg-config --cflags libpipewire-0.3)"
read -r -a PW_LIBS <<< "$(pkg-config --libs libpipewire-0.3)"
PULSE_PKGS=(libpulse libpulse-mainloop-glib glib-2.0)
read -r -a PULSE_CFLAGS <<< "$(pkg-config --cflags "${PULSE_PKGS[@]}")"
read -r -a PULSE_LIBS <<< "$(pkg-config --libs "${PULSE_PKGS[@]}")"

# The build functions are called by name from run_arm.
# shellcheck disable=SC2317
build_vchan() {   # ARM BIN
    local v=$TREES/qubes-core-vchan-xen/$1/vchan h=$OUT/harnesses/vchan
    gcc "${CFLAGS_COMMON[@]}" -D_GNU_SOURCE -U_FORTIFY_SOURCE -D_FORTIFY_SOURCE=0 \
        -I"$h/stubs" -I"$v" -Wl,--wrap=asprintf -Wl,--wrap=free -o "$2" \
        "$h/test-vchan.c" "$h/stubs/xen-stubs.c" "$v/init.c" "$v/io.c"
}

# shellcheck disable=SC2317
build_pw() {   # ARM BIN
    local d=$TREES/qubes-gui-agent-linux/$1 h=$OUT/harnesses/pw-module
    gcc "${CFLAGS_COMMON[@]}" -Wno-missing-field-initializers \
        -Wno-unused-parameter -fno-strict-aliasing -D_GNU_SOURCE \
        "${PW_CFLAGS[@]}" -I"$VCHAN_INC" -I"$QDB_INC" -I"$d/include" \
        -I"$d/pipewire" -o "$2" "$h/test-pw-module.c" "${PW_LIBS[@]}" -lm
}

# shellcheck disable=SC2317
build_pacat() {   # ARM BIN
    local d=$TREES/qubes-gui-daemon/$1/pulse h=$OUT/harnesses/pacat
    gcc "${CFLAGS_COMMON[@]}" -fcf-protection -fstack-clash-protection \
        -D_GNU_SOURCE= "${PULSE_CFLAGS[@]}" -I"$VCHAN_INC" -I"$QDB_INC" \
        -I"$d" -o "$2" "$h/test-pacat.c" "${PULSE_LIBS[@]}"
}

# A launcher that runs the two shell harnesses on one arm's scripts.
# shellcheck disable=SC2317
build_udev() {   # ARM BIN
    local d=$TREES/qubes-linux-utils/$1/udev h=$OUT/harnesses/udev
    cat > "$2" <<EOF
#!/bin/bash
bash '$h/test-udev-block.sh' '$d/udev-block-add-change'
rc1=\$?
bash '$h/test-dmroot-udev.sh' '$d/qubes-dmroot-udev'
rc2=\$?
exit \$((rc1 + rc2))
EOF
    chmod +x "$2"
}

for h in vchan:build_vchan pw-module:build_pw pacat:build_pacat udev:build_udev; do
    name=${h%%:*} build=${h##*:}
    echo "== harness $name =="
    run_arm "$name" base "$build" fail
    run_arm "$name" fix "$build" pass
    echo
done

# ---- shell checks on the patched scripts ----

echo "== shell checks =="
U=$TREES/qubes-linux-utils
bash -n "$U/fix/udev/udev-block-add-change"
result "$?" "udev-block-add-change passes bash -n"
bash -n "$U/fix/udev/qubes-dmroot-udev"
result "$?" "qubes-dmroot-udev passes bash -n"
for s in udev-block-add-change qubes-dmroot-udev; do
    before=$(shellcheck -S warning -f gcc "$U/base/udev/$s" | grep -c .)
    after=$(shellcheck -S warning -f gcc "$U/fix/udev/$s" | grep -c .)
    [ "$after" -le "$before" ]
    result "$?" "$s: shellcheck warnings $before -> $after, none added"
done
shellcheck -x "$OUT"/harnesses/udev/*.sh "$OUT/verify.sh"
result "$?" "the harness scripts and verify.sh are clean under shellcheck"
echo

if [ "$failures" = 0 ]; then
    echo "all checks passed"
else
    echo "$failures checks failed"
fi
exit "$((failures > 0))"
