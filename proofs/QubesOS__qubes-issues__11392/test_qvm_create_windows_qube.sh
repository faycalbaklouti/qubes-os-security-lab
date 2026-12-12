#!/bin/bash
set -u

repo=$(readlink -f "$1")
label=$2
root=$(readlink -f "$3")
rm -rf "$root"
mkdir -p "$root"
root=$(readlink -f "$root")

fail() { echo "FAIL: $*" >&2; exit 1; }

make_repo() {
    local dir=$1 signed_head=$2
    mkdir -p "$dir"
    git -C "$dir" init -q
    git -C "$dir" config user.name "Test Maintainer"
    git -C "$dir" config user.email "test@example.invalid"
    git -C "$dir" config user.signingkey "test@example.invalid"
    echo "echo SAFE_ROOT" > "$dir/qvm-create-windows-qube"
    GNUPGHOME="$root/gnupg" gpg --batch --armor --export test@example.invalid > "$dir/maintainers.asc"
    git -C "$dir" add .
    GNUPGHOME="$root/gnupg" git -C "$dir" commit -q -S -m "signed root"
    if [ "$signed_head" = yes ]; then
        echo "echo SIGNED_HEAD_OK" > "$dir/qvm-create-windows-qube"
    else
        echo "echo UNSIGNED_HEAD_DOM0_PAYLOAD" > "$dir/qvm-create-windows-qube"
    fi
    git -C "$dir" add qvm-create-windows-qube
    if [ "$signed_head" = yes ]; then
        GNUPGHOME="$root/gnupg" git -C "$dir" commit -q -S -m "signed head"
    else
        git -C "$dir" commit -q --no-gpg-sign -m "unsigned head"
    fi

}
mkdir -p "$root/gnupg"
chmod 700 "$root/gnupg"
GNUPGHOME="$root/gnupg" gpg --batch --pinentry-mode loopback --passphrase "" \
    --quick-generate-key "Test Maintainer <test@example.invalid>" default default never >/dev/null 2>&1
make_repo "$root/repo-unsigned-head" no
make_repo "$root/repo-signed-head" yes

sandbox_installer() {
    local source=$1 dest=$2 fixture=$3
    sed -e "s|/usr/lib/qubes/qubes-windows-tools.iso|$fixture/qwt.iso|g" \
        -e "s|/usr/bin/qvm-create-windows-qube|$fixture/installed-qvm-create-windows-qube|g" \
        "$source" > "$dest"
    chmod +x "$dest"
}

make_mocks() {
    local mocks=$1 cmd
    mkdir -p "$mocks"
    for cmd in qvm-create qvm-volume qvm-start qvm-shutdown qvm-appmenus qvm-sync-appmenus qvm-firewall qvm-tags; do
        printf '#!/bin/bash\nexit 0\n' > "$mocks/$cmd"
    done
    cat > "$mocks/hostname" <<'MOCK'
#!/bin/bash
echo dom0
MOCK
    cat > "$mocks/sudo" <<'MOCK'
#!/bin/bash
exec "$@"
MOCK
    cat > "$mocks/qubes-prefs" <<'MOCK'
#!/bin/bash
echo test-template
MOCK
    cat > "$mocks/qvm-prefs" <<'MOCK'
#!/bin/bash
if [ "$2" = netvm ] && [ "$#" -eq 2 ]; then
    cat "$FIXTURE/netvm.state"
elif [ "$2" = netvm ]; then
    printf '%s' "$3" > "$FIXTURE/netvm.state"
fi
exit 0
MOCK
    cat > "$mocks/qvm-check" <<'MOCK'
#!/bin/bash
if [ "${MODE:-}" = policy ] && [ "${1:-}" != --running ]; then
    exit 1
fi
exit 0
MOCK
    cat > "$mocks/qvm-run" <<'MOCK'
#!/bin/bash
cmd="${@: -1}"
if [ "${MODE:-}" = install ] && [[ "$cmd" == *"git verify-commit"* ]]; then
    GNUPGHOME="$GNUPGHOME" gpg --batch --import "$VERIFY_REPO/maintainers.asc" >/dev/null 2>&1
    if grep -q "git verify-commit HEAD" "$SCRIPT_UNDER_TEST"; then
        GNUPGHOME="$GNUPGHOME" git -C "$VERIFY_REPO" verify-commit HEAD >/dev/null 2>&1 || exit 1
    else
        GNUPGHOME="$GNUPGHOME" git -C "$VERIFY_REPO" verify-commit $(git -C "$VERIFY_REPO" rev-list --max-parents=0 HEAD) >/dev/null 2>&1 || exit 1
    fi
    [ "${FAIL_VERIFY:-0}" = 1 ] && exit 1
    exit 0
fi
if [ "${MODE:-}" = install ] && [[ "$cmd" == cat*qvm-create-windows-qube* ]]; then
    cat "$VERIFY_REPO/qvm-create-windows-qube"
    exit 0
fi
if [ "${MODE:-}" = policy ] && [[ "$cmd" == *"qvm-copy-to-vm"* ]] && [ "${FAIL_POST_COPY:-0}" = 1 ]; then
    exit 1
fi
exit 0
MOCK
    cat > "$mocks/awk" <<'MOCK'
#!/bin/bash
echo "${QUBES_VERSION_MOCK:-R4.3}"
MOCK
    cat > "$mocks/qvm-features" <<'MOCK'
#!/bin/bash
[ "${2:-}" = os ] && echo Windows
exit 0
MOCK
    cat > "$mocks/pgrep" <<'MOCK'
#!/bin/bash
n=0
[ -f "$FIXTURE/pgrep.count" ] && n=$(cat "$FIXTURE/pgrep.count")
n=$((n + 1))
echo "$n" > "$FIXTURE/pgrep.count"
[ "$n" -eq 1 ]
MOCK
    chmod +x "$mocks"/*
}

run_install_case() {
    local case_name=$1 verify_repo=$2 fail_verify=$3
    local fixture="$root/$case_name"
    mkdir -p "$fixture"
    : > "$fixture/qwt.iso"
    : > "$fixture/netvm.state"
    make_mocks "$fixture/mocks"
    sandbox_installer "$repo/install.sh" "$fixture/install.sh" "$fixture"
    set +e
    env MODE=install FIXTURE="$fixture" SCRIPT_UNDER_TEST="$fixture/install.sh" \
        VERIFY_REPO="$verify_repo" GNUPGHOME="$root/gnupg" FAIL_VERIFY="$fail_verify" \
        PATH="$fixture/mocks:$PATH" "$fixture/install.sh" > "$fixture/output.log" 2>&1
    local rc=$?
    set -e
    local netvm=present payload=no
    [ -s "$fixture/netvm.state" ] || netvm=empty
    [ -s "$fixture/installed-qvm-create-windows-qube" ] && payload=yes
    echo "$label $case_name: exit=$rc netvm=$netvm test_payload_installed=$payload"
    case "$case_name" in
        unsigned-head)
            if [ "$label" = pre ]; then
                [ "$rc" -eq 0 ] && [ "$payload" = yes ] || fail "pre-fix unsigned HEAD was not accepted as expected"
            else
                [ "$rc" -ne 0 ] && [ "$payload" = no ] || fail "patched installer accepted unsigned HEAD"
            fi
            ;;
        signed-head-success)
            [ "$rc" -eq 0 ] && [ "$netvm" = empty ] || fail "valid signed HEAD did not install and airgap normally"
            [ "$payload" = yes ] || fail "valid signed HEAD produced no dom0 script"
            ;;
        forced-verify-error)
            [ "$rc" -ne 0 ] || fail "forced verification error did not abort"
            if [ "$label" = pre ]; then
                [ "$netvm" = present ] || fail "pre-fix failure did not expose expected network leak"
            else
                [ "$netvm" = empty ] || fail "patched installer left resources qube networked"
            fi
            ;;
    esac
}

set -e
run_install_case unsigned-head "$root/repo-unsigned-head" 0
run_install_case signed-head-success "$root/repo-signed-head" 0
run_install_case forced-verify-error "$root/repo-signed-head" 1

sandbox_main() {
    local source=$1 dest=$2 fixture=$3
    sed -e "s|/usr/lib/qubes/qubes-windows-tools.iso|$fixture/qwt.iso|g" \
        -e "s|/etc/qubes/policy.d|$fixture/policy.d|g" \
        -e "s|/etc/qubes-rpc/policy/qubes.Filecopy|$fixture/policy.d/qubes.Filecopy|g" \
        "$source" > "$dest"
    chmod +x "$dest"
}

run_policy_case() {
    local case_name=$1 fail_copy=$2 version=${3:-R4.3}
    local fixture="$root/$case_name"
    mkdir -p "$fixture/policy.d"
    [ "$version" = R4.0 ] && echo "# existing policy" > "$fixture/policy.d/qubes.Filecopy"
    : > "$fixture/qwt.iso"
    : > "$fixture/netvm.state"
    make_mocks "$fixture/mocks"
    sandbox_main "$repo/qvm-create-windows-qube" "$fixture/qvm-create-windows-qube" "$fixture"
    set +e
    env MODE=policy FIXTURE="$fixture" SCRIPT_UNDER_TEST="$fixture/qvm-create-windows-qube" \
        VERIFY_REPO="$root/repo-signed-head" GNUPGHOME="$root/gnupg" FAIL_POST_COPY="$fail_copy" QUBES_VERSION_MOCK="$version" \
        PATH="$fixture/mocks:$PATH" "$fixture/qvm-create-windows-qube" \
        -i test.iso -a test.xml test-windows > "$fixture/output.log" 2>&1
    local rc=$?
    set -e
    local count
    if [ "$version" = R4.0 ]; then
        count=$(grep -c "^windows-mgmt test-windows allow$" "$fixture/policy.d/qubes.Filecopy" || true)
    else
        count=$(find "$fixture/policy.d" -type f -name "*.policy" | wc -l)
    fi
    echo "$label $case_name: exit=$rc remaining_allow_entries=$count"
    if [ "$fail_copy" = 1 ]; then
        [ "$rc" -ne 0 ] || fail "forced post-copy error did not abort"
        if [ "$label" = pre ]; then
            [ "$count" -eq 1 ] || fail "pre-fix error did not leave expected stale policy"
        else
            [ "$count" -eq 0 ] || fail "patched error path left stale policy"
        fi
    else
        [ "$rc" -eq 0 ] && [ "$count" -eq 0 ] || fail "normal path regressed"
    fi
}

run_policy_case policy-error 1
run_policy_case policy-success 0
run_policy_case policy-error-r40 1 R4.0
run_policy_case policy-success-r40 0 R4.0
echo "$label: ALL ASSERTIONS PASSED"
