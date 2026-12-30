#!/bin/bash
# Runs the scripts of qubes-trousers-changer against stand-ins for the TPM
# tools, /var/lib and /sys.
# Usage: trousers_changer_harness.sh TREE
tree="$(readlink -f "$1")"
work="$(mktemp -d "${TMPDIR:-/tmp}/trousers-changer.XXXXXX")" || exit 2
trap 'rm -rf "$work"' EXIT
failures=0
check() { # DESCRIPTION EXPECTED ACTUAL
    if [ "$2" = "$3" ]; then echo "ok: $1"; else
        echo "FAIL: $1: expected '$2', got '$3'"
        failures=$((failures + 1))
    fi
}

stubs="$work/stubs"; lib="$work/lib"; sys="$work/sys"; state="$work/state"; tmp="$work/tmp"
mkdir -p "$stubs" "$tmp"
export TMPDIR="$tmp" STATE="$state" LIB="$lib"

# the scripts with the stand-in directories in place of the real ones
for s in tpm2_id tpm_id trousers_changer_identify trousers_changer_migrate; do
    sed "s|/var/lib/tpm|$lib/tpm|g; s|/sys/class|$sys/class|g" "$tree/sbin/$s" > "$stubs/$s"
    chmod +x "$stubs/$s"
done
# the identify script runs install as tss
cat > "$stubs/install" <<'EOF'
#!/bin/sh
args=
while [ $# -gt 0 ]; do
    case "$1" in -o|-g) shift;; *) args="$args $1";; esac
    shift
done
[ -n "$FAIL_INSTALL_UNKNOWN" ] && case "$args" in *tpms/unknown) exit 1;; esac
exec /usr/bin/install $args
EOF
# tpm2 tools: a policy session takes a slot of the TPM until it is flushed
cat > "$stubs/tpm2_nvreadpublic" <<'EOF'
#!/bin/sh
[ -z "$NO_NV" ] && echo "attributes: writedefine"
[ -z "$NO_NV" ]
EOF
cat > "$stubs/tpm2_startauthsession" <<'EOF'
#!/bin/sh
while [ $# -gt 0 ]; do [ "$1" = -S ] && s="$2"; shift; done
echo context > "$s"
echo "$s" >> "$STATE/sessions"
EOF
cat > "$stubs/tpm2_policycommandcode" <<'EOF'
#!/bin/sh
[ -z "$FAIL_POLICY" ]
EOF
cat > "$stubs/tpm2_nvread" <<'EOF'
#!/bin/sh
[ -n "$FAIL_NVREAD" ] && exit 1
printf '\001\002\003\004\005\006\007\010\011\012\013\014\015\016\017\020\021\022\023\024'
EOF
cat > "$stubs/tpm2_flushcontext" <<'EOF'
#!/bin/sh
[ -f "$1" ] || exit 1
echo "$1" >> "$STATE/flushed"
EOF
# TPM 1.2 tools and the daemon
cat > "$stubs/tcsd" <<'EOF'
#!/bin/sh
echo started >> "$STATE/tcsd"
EOF
cat > "$stubs/killall" <<'EOF'
#!/bin/sh
echo "killall $*" >> "$STATE/tcsd"
EOF
cat > "$stubs/tpm_nvinfo" <<'EOF'
#!/bin/sh
echo WRITEDEFINE
EOF
cat > "$stubs/tpm_nvread_stdout" <<'EOF'
#!/bin/sh
printf '\377\376\375\374\373\372\371\370\367\366\365\364\363\362\361\360\357\356\355\354'
EOF
chmod +x "$stubs"/*
export PATH="$stubs:$PATH"

reset() { rm -rf "$state" "$lib" "$sys" "$tmp"/*; mkdir -p "$state" "$lib" "$sys/class/tpm/tpm0"; unset NO_NV FAIL_NVREAD FAIL_POLICY FAIL_INSTALL_UNKNOWN; }
loaded() { # sessions started and not flushed
    [ -f "$state/sessions" ] || { echo 0; return; }
    local n=0 s
    while read -r s; do grep -qx "$s" "$state/flushed" 2>/dev/null || n=$((n + 1)); done < "$state/sessions"
    echo $n
}
files() { find "$tmp" -type f | wc -l; }
id2="0102030405060708090a0b0c0d0e0f1011121314"

# tpm2_id
reset
out="$(tpm2_id)"; rc=$?
check "tpm2_id: exit status" 0 $rc
check "tpm2_id: ID" "$id2" "$out"
check "tpm2_id: no session left" 0 "$(loaded)"
check "tpm2_id: no temporary file left" 0 "$(files)"

reset; export FAIL_NVREAD=1
out="$(tpm2_id 2>/dev/null)"; rc=$?
check "tpm2_id, nvread fails: exit status" 1 $rc
check "tpm2_id, nvread fails: no session left" 0 "$(loaded)"
check "tpm2_id, nvread fails: no temporary file left" 0 "$(files)"

reset; export FAIL_POLICY=1
out="$(tpm2_id 2>/dev/null)"; rc=$?
check "tpm2_id, policy fails: exit status" 1 $rc
check "tpm2_id, policy fails: no session left" 0 "$(loaded)"
check "tpm2_id, policy fails: no temporary file left" 0 "$(files)"

reset; export NO_NV=1
out="$(tpm2_id 2>/dev/null)"
check "tpm2_id, no NVRAM area: output" unknown "$out"
check "tpm2_id, no NVRAM area: nothing created" 0 "$(files)"

# trousers_changer_identify
link() { readlink "$lib/tpm"; }
reset; echo 2 > "$sys/class/tpm/tpm0/tpm_version_major"
trousers_changer_identify 2>/dev/null; rc=$?
check "identify, TPM 2.0: exit status" 0 $rc
check "identify, TPM 2.0: link" "tpms/$id2" "$(link)"
check "identify, TPM 2.0: tcsd not started" 0 "$(cat "$state/tcsd" 2>/dev/null | wc -l)"

reset; echo 1 > "$sys/class/tpm/tpm0/tpm_version_major"
trousers_changer_identify 2>/dev/null; rc=$?
check "identify, TPM 1.2: exit status" 0 $rc
check "identify, TPM 1.2: link" "tpms/fffefdfcfbfaf9f8f7f6f5f4f3f2f1f0efeeedec" "$(link)"
check "identify, TPM 1.2: tcsd started and stopped" "started killall -w tcsd" "$(tr '\n' ' ' < "$state/tcsd" | sed 's/ $//')"

reset   # no version file, as without a TPM
export NO_NV=1
trousers_changer_identify 2>/dev/null; rc=$?
check "identify, no version file: exit status" 0 $rc
check "identify, no version file: link" tpms/unknown "$(link)"

reset; echo 2 > "$sys/class/tpm/tpm0/tpm_version_major"
for bad in "" "xyz" "0102" "$id2 extra" "${id2}00" "0102030405060708090A0B0C0D0E0F1011121314" \
    $'unknown\nextra' $'unknown\n../../etc' "$id2"$'\nextra' $'extra\n'"$id2"; do
    shown="${bad//$'\n'/\\n}"
    cat > "$stubs/tpm2_id" <<EOF
#!/bin/sh
echo "$bad"
EOF
    rm -f "$lib/tpm"
    trousers_changer_identify 2>/dev/null; rc=$?
    check "identify, ID '$shown': exit status" 0 $rc
    check "identify, ID '$shown': link" tpms/unknown "$(link)"
done
sed "s|/var/lib/tpm|$lib/tpm|g; s|/sys/class|$sys/class|g" "$tree/sbin/tpm2_id" > "$stubs/tpm2_id"

# trousers_changer_migrate
reset; echo 2 > "$sys/class/tpm/tpm0/tpm_version_major"
mkdir "$lib/tpm"; echo data > "$lib/tpm/system.data"
trousers_changer_migrate 2>/dev/null; rc=$?
check "migrate: exit status" 0 $rc
check "migrate: data moved" data "$(cat "$lib/tpm/system.data" 2>/dev/null)"
check "migrate: no leftover" "" "$(ls -d "$lib"/tpm.migrating 2>/dev/null)"

reset; echo 2 > "$sys/class/tpm/tpm0/tpm_version_major"
mkdir "$lib/tpm"; echo data > "$lib/tpm/system.data"
export FAIL_INSTALL_UNKNOWN=1   # the identify script stops at its first step
trousers_changer_migrate 2>/dev/null; rc=$?
check "migrate, identify fails: exit status" 1 $rc
check "migrate, identify fails: directory restored" data "$(cat "$lib/tpm/system.data" 2>/dev/null)"
check "migrate, identify fails: /var/lib/tpm is a directory" "" "$(readlink "$lib/tpm")"
check "migrate, identify fails: no leftover" "" "$(ls -d "$lib"/tpm.migrating 2>/dev/null)"
unset FAIL_INSTALL_UNKNOWN
trousers_changer_migrate 2>/dev/null; rc=$?
check "migrate, second try: exit status" 0 $rc
check "migrate, second try: data moved" data "$(cat "$lib/tpm/system.data" 2>/dev/null)"

[ "$failures" -eq 0 ]
