#!/bin/sh
# Pre-fix against post-fix run of every harness in harnesses/.
#
# Usage: verify.sh [WORKTREES_DIR]
#
# WORKTREES_DIR holds one checkout per repository, with the patches applied on top of the base commit
# (default: ../worktrees).
#
# For each harness the script cuts the functions under test out of the sources at the base commit (pre-fix) and at
# HEAD (post-fix) with git show, builds the harness once for each with gcc -Wall -Wextra -Werror and
# AddressSanitizer plus UBSan, and runs every case against both builds. A case is expected to FAIL on the pre-fix
# build and to PASS on the post-fix build, except the cases marked PASS in the lists below, which are controls and
# must pass on both. The script then compiles each changed C file with the MinGW-w64 headers (-fsyntax-only) and
# checks that the patches add no diagnostic, and checks the shell syntax of mido.sh. The MinGW-w64 check needs the
# headers of the sibling repositories in REPOS (default: ../../repos) and skips a file whose header it can't find.
# The exit status is 0 only if every expectation holds.
set -u

HERE=$(cd "$(dirname "$0")" && pwd)
HARN=$HERE/harnesses
WTS=$(cd "${1:-$HERE/../worktrees}" && pwd) || exit 2
TMP=$(mktemp -d "${TMPDIR:-/tmp}/qwt-verify.XXXXXX") || exit 2
trap 'rm -rf "$TMP"' EXIT INT TERM

BASE_CA=02d51a15f681
BASE_GA=e32cf3a072f7
BASE_WU=4bc6bebc827e
BASE_XI=e2ae4b01e407
BASE_XN=cea857289225
BASE_QV=03920d6662f4

CORE=$WTS/qubes-core-agent-windows
GUI=$WTS/qubes-gui-agent-windows
UTILS=$WTS/qubes-windows-utils
XENIFACE=$WTS/xeniface
XENNET=$WTS/xennet
QVM=$WTS/qvm-create-windows-qube

CFLAGS="-Wall -Wextra -Werror -g -O0 -fno-omit-frame-pointer -fsanitize=address,undefined \
-fno-sanitize-recover=undefined"

status=0
total=0

# rev_of VARIANT BASE: the revision a variant is built from
rev_of() {
    if [ "$1" = pre ]; then echo "$2"; else echo HEAD; fi
}

# extract WT REV FILE ARGS...: extract_c.py on FILE as it is at REV
extract() {
    wt=$1 rev=$2 file=$3
    shift 3
    git -C "$wt" show "$rev:$file" > "$TMP/src.c" || exit 3
    python3 "$HARN/extract_c.py" "$TMP/src.c" "$@" || exit 3
}

# build NAME VARIANT SRC_INC [HDR_INC]: harnesses/h_NAME.c with the sources and
# the declarations that were cut out of the repository
build() {
    : > "$TMP/empty.inc"
    gcc $CFLAGS -I"$HARN" -DVARIANT_NAME="\"$2-fix\"" -DSRC_INC="\"$3\"" \
        -DHDR_INC="\"${4:-$TMP/empty.inc}\"" -o "$TMP/$1_$2" "$HARN/h_$1.c" || exit 3
}

# run_case NAME CASE EXPECT [ASAN_OPTIONS]
# EXPECT is FAIL when the case must fail before the fix, and PASS for a control.
run_case() {
    name=$1 case=$2 expect=$3 asan=detect_stack_use_after_return=0:${4:-detect_leaks=1}
    total=$((total + 1))
    for v in pre post; do
        out=$(ASAN_OPTIONS=$asan UBSAN_OPTIONS=print_stacktrace=0 "$TMP/${name}_$v" "$case" 2>&1)
        rc=$?
        printf '%s\n' "$out" | grep -v '^    #[0-9][0-9]* \|^$\|^=\+[0-9]*=\+$\|^Shadow\|^  0x\|^  [a-z ]*:\|^==[0-9]*==ABORTING\|SUMMARY' | head -14
        echo "  exit code: $rc"
        eval "rc_$v=$rc"
    done
    verdict=ok
    [ "$rc_post" -eq 0 ] || verdict=BAD
    if [ "$expect" = FAIL ]; then
        [ "$rc_pre" -ne 0 ] || verdict=BAD
    else
        [ "$rc_pre" -eq 0 ] || verdict=BAD
    fi
    [ "$verdict" = ok ] || status=1
    printf 'RESULT %-3s %-34s pre-fix %-4s post-fix %-4s expected pre-fix %s\n' "$verdict" "$name/$case" \
        "$([ "$rc_pre" -eq 0 ] && echo PASS || echo FAIL)" "$([ "$rc_post" -eq 0 ] && echo PASS || echo FAIL)" "$expect" \
        | tee -a "$TMP/results"
    echo
}

# ---- core agent: file-receiver/unpack.c ----
unpack_hdr() {
    extract "$CORE" "$1" src/qubes-rpc-services/common/filecopy.h --struct 'struct file_header'
    echo '#pragma pack(push)'
    echo '#pragma pack(1)'
    extract "$CORE" "$1" src/qubes-rpc-services/common/filecopy.h --struct 'struct result_header' \
        --struct 'struct result_header_ext'
    echo '#pragma pack(pop)'
}
unpack_src() {
    extract "$CORE" "$1" src/qubes-rpc-services/file-receiver/unpack.c \
        --fn xutftowcsn --fn xutftowcs_path_ex --fn xutftowcs_path --fn ReadWithCrc \
        --fn SendStatusAndCrc --fn SendStatusAndExit --fn-opt IsDosDeviceName \
        --fn-opt ContainsDosDeviceName --fn SanitizePath --fn ReceiveFiles
}
for v in pre post; do
    unpack_hdr "$(rev_of $v $BASE_CA)" > "$TMP/unpack_hdr_$v.inc"
    unpack_src "$(rev_of $v $BASE_CA)" > "$TMP/unpack_src_$v.inc"
    build unpack $v "$TMP/unpack_src_$v.inc" "$TMP/unpack_hdr_$v.inc"
done
echo "=== file-receiver unpack.c: base $BASE_CA against $(git -C "$CORE" rev-parse --short=12 HEAD) ==="
for c in "result_header_pad FAIL" "truncated_between_files FAIL" "empty_stream FAIL" \
         "dos_devices_refused FAIL" "clean_end PASS" "normal_names_accepted PASS"; do
    # shellcheck disable=SC2086
    run_case unpack $c detect_leaks=0
done

# ---- core agent: qrexec-agent/qrexec-agent.c ----
qrexec_src() {
    extract "$CORE" "$1" src/qrexec-agent/qrexec-agent.c --fn StrReplace --fn ExtractRpcArgument \
        --fn InterceptRPCRequest --fn ProcessAutostarts
}
for v in pre post; do
    qrexec_src "$(rev_of $v $BASE_CA)" > "$TMP/qrexec_$v.inc"
    build qrexec_agent $v "$TMP/qrexec_$v.inc"
done
echo "=== qrexec-agent.c: base $BASE_CA against $(git -C "$CORE" rev-parse --short=12 HEAD) ==="
for c in "whitespace_only_config FAIL" "empty_config_file FAIL" "autostart_entries FAIL" "valid_config PASS" "autostart_single_entry PASS"; do
    # shellcheck disable=SC2086
    run_case qrexec_agent $c detect_leaks=0
done

# ---- core agent: autologon/autologon.c ----
autologon_src() {
    extract "$CORE" "$1" src/autologon/autologon.c --fn GenerateRandomPassword --fn SetUserPassword \
        --fn SetAutologonRegistry --fn SetAutologonPassword --fn main
}
for v in pre post; do
    autologon_src "$(rev_of $v $BASE_CA)" > "$TMP/autologon_$v.inc"
    build autologon $v "$TMP/autologon_$v.inc"
done
echo "=== autologon.c: base $BASE_CA against $(git -C "$CORE" rev-parse --short=12 HEAD) ==="
for c in "console_session_user FAIL" "password_changed_last FAIL" "password_changed_after_the_secret FAIL" \
         "wiped_on_failure FAIL" "wiped_on_success PASS"; do
    # shellcheck disable=SC2086
    run_case autologon $c detect_leaks=0
done

# ---- windows-utils: pipe-server.c ----
pipe_src() {
    extract "$UTILS" "$1" src/pipe-server.c --struct 'typedef struct _PIPE_CLIENT' \
        --struct 'typedef struct _PIPE_SERVER' --fn QpsAllocateClientId --fn QpsGetClientRaw \
        --fn QpsGetClient --fn QpsReleaseClient --fn QpsDisconnectClient \
        --fn QpsDisconnectClientInternal --fn QpsMainLoop
}
for v in pre post; do
    pipe_src "$(rev_of $v $BASE_WU)" > "$TMP/pipe_$v.inc"
    build pipe_server $v "$TMP/pipe_$v.inc"
done
echo "=== pipe-server.c: base $BASE_WU against $(git -C "$UTILS" rev-parse --short=12 HEAD) ==="
for c in "refcount_race FAIL" "cancel_blocked_io FAIL" "create_pipe_failure FAIL" "create_inbound_pipe_failure FAIL" \
         "disconnect_idle_client PASS"; do
    # shellcheck disable=SC2086
    run_case pipe_server $c detect_leaks=0
done

# ---- windows-utils: qubes-io.c ----
io_src() {
    extract "$UTILS" "$1" src/qubes-io.c --fn QioWriteBuffer --fn QioReadUntilEof --fn QioCopyUntilEof
}
for v in pre post; do
    io_src "$(rev_of $v $BASE_WU)" > "$TMP/io_$v.inc"
    build qubes_io $v "$TMP/io_$v.inc"
done
echo "=== qubes-io.c: base $BASE_WU against $(git -C "$UTILS" rev-parse --short=12 HEAD) ==="
for c in "read_error_after_data FAIL" "read_error_at_once FAIL" "read_error_then_broken_pipe FAIL" \
         "broken_pipe_is_the_end PASS" \
         "handle_eof_is_the_end PASS" "zero_read_is_the_end PASS" "write_failure PASS"; do
    # shellcheck disable=SC2086
    run_case qubes_io $c detect_leaks=0
done

# ---- windows-utils: exec.c ----
exec_src() {
    extract "$UTILS" "$1" include/exec.h --macro QUBES_ARGUMENT_SEPARATOR
    extract "$UTILS" "$1" src/exec.c --line '^static WCHAR\* g_OriginalCommandLine' --fn GetArgument
}
for v in pre post; do
    exec_src "$(rev_of $v $BASE_WU)" > "$TMP/exec_$v.inc"
    build exec $v "$TMP/exec_$v.inc"
done
echo "=== exec.c: base $BASE_WU against $(git -C "$UTILS" rev-parse --short=12 HEAD) ==="
for c in "unquoted_without_arguments FAIL" "unterminated_quote_without_arguments FAIL" "empty_command_line FAIL" \
         "quoted_without_arguments PASS" "unquoted_with_arguments PASS" "quoted_with_arguments PASS"; do
    # shellcheck disable=SC2086
    run_case exec $c detect_leaks=0
done

# ---- gui agent: watchdog/watchdog.c ----
watchdog_src() {
    extract "$GUI" "$1" watchdog/watchdog.c --fn IsProcessRunning --fn StartTargetProcess
}
for v in pre post; do
    watchdog_src "$(rev_of $v $BASE_GA)" > "$TMP/watchdog_$v.inc"
    build watchdog $v "$TMP/watchdog_$v.inc"
done
echo "=== watchdog.c: base $BASE_GA against $(git -C "$GUI" rev-parse --short=12 HEAD) ==="
for c in "application_name_is_the_path FAIL" "tokens_closed_after_start FAIL" \
         "tokens_closed_when_create_fails FAIL" "tokens_closed_when_duplicate_fails FAIL" \
         "tokens_closed_when_session_fails FAIL" "longer_process_name_ignored FAIL" \
         "exact_process_name_found PASS"; do
    # shellcheck disable=SC2086
    run_case watchdog $c detect_leaks=0
done

# ---- gui agent: send.c and vchan-handlers.c ----
gui_src() {
    extract "$GUI" "$1" gui-agent/vchan.h --macro VCHAN_SEND_MSG
    extract "$GUI" "$1" gui-agent/send.c --fn SendWindowName
    extract "$GUI" "$1" gui-agent/vchan-handlers.c --fn HandleMotion
}
for v in pre post; do
    gui_src "$(rev_of $v $BASE_GA)" > "$TMP/gui_$v.inc"
    build gui_agent $v "$TMP/gui_$v.inc"
done
echo "=== send.c, vchan-handlers.c: base $BASE_GA against $(git -C "$GUI" rev-parse --short=12 HEAD) ==="
for c in "window_name_cleared FAIL" "motion_holds_the_window_lock FAIL" "motion_for_a_window_that_is_gone PASS"; do
    # shellcheck disable=SC2086
    run_case gui_agent $c detect_leaks=0
done

# ---- xennet: transmitter.c ----
xennet_hdr() {
    extract "$XENNET" "$1" include/vif_interface.h --struct 'typedef enum _XENVIF_PACKET_HASH_ALGORITHM {' \
        --struct 'typedef enum _XENVIF_PACKET_HASH_TYPE {' --struct 'struct _XENVIF_PACKET_HASH_V2 {' \
        --line '^typedef struct _XENVIF_PACKET_HASH_V2 XENVIF_PACKET_HASH'
}
xennet_src() {
    extract "$XENNET" "$1" src/xennet/transmitter.c --fn __TransmitterHash
}
for v in pre post; do
    xennet_hdr "$(rev_of $v $BASE_XN)" > "$TMP/xennet_hdr_$v.inc"
    xennet_src "$(rev_of $v $BASE_XN)" > "$TMP/xennet_src_$v.inc"
    build xennet $v "$TMP/xennet_src_$v.inc" "$TMP/xennet_hdr_$v.inc"
done
echo "=== transmitter.c: base $BASE_XN against $(git -C "$XENNET" rev-parse --short=12 HEAD) ==="
for c in "no_hash_has_type_none FAIL" "tcp_ipv4_hash PASS"; do
    # shellcheck disable=SC2086
    run_case xennet $c
done

# ---- xeniface: xencontrol.c ----
xencontrol_hdr() {
    extract "$XENIFACE" "$1" include/xeniface_ioctls.h \
        --struct 'typedef enum _XENIFACE_GNTTAB_PAGE_FLAGS {' \
        --struct 'typedef struct _XENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_OUT {' \
        --struct 'typedef struct _XENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_IN_V2 {' \
        --struct 'typedef struct _XENIFACE_GNTTAB_REVOKE_FOREIGN_ACCESS_IN_V2 {' \
        --struct 'typedef struct _XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_OUT {'
    echo 'typedef struct _XENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_OUT XENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_OUT_V2;'
    echo 'typedef struct _XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_OUT XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_OUT_V2;'
    extract "$XENIFACE" "$1" include/xeniface_ioctls.h \
        --struct 'typedef struct _XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN_V2 {' \
        --struct 'typedef struct _XENIFACE_GNTTAB_UNMAP_FOREIGN_PAGES_IN_V2 {'
    extract "$XENIFACE" "$1" src/xencontrol/xencontrol_private.h \
        --struct-opt 'typedef struct _XENCONTROL_PENDING {' --struct 'typedef struct _XENCONTROL_CONTEXT {'
}
xencontrol_src() {
    extract "$XENIFACE" "$1" src/xencontrol/xencontrol.c --fn _Log --fn-opt _PendingCreate \
        --fn-opt _PendingDestroy --fn-opt _PendingAdd --fn-opt _PendingComplete --fn XcOpen --fn XcClose \
        --fn XcGnttabPermitForeignAccess2 --fn XcGnttabRevokeForeignAccess --fn XcGnttabMapForeignPages \
        --fn XcGnttabUnmapForeignPages
}
for v in pre post; do
    xencontrol_hdr "$(rev_of $v $BASE_XI)" > "$TMP/xencontrol_hdr_$v.inc"
    xencontrol_src "$(rev_of $v $BASE_XI)" > "$TMP/xencontrol_src_$v.inc"
    build xencontrol $v "$TMP/xencontrol_src_$v.inc" "$TMP/xencontrol_hdr_$v.inc"
done
echo "=== xencontrol.c: base $BASE_XI against $(git -C "$XENIFACE" rev-parse --short=12 HEAD) ==="
for c in "grant_outlives_the_call FAIL" "map_outlives_the_call FAIL" "two_grants_revoked_out_of_order FAIL" \
         "close_with_a_request_pending FAIL" "close_waits_for_the_cancelled_request FAIL" \
         "revoke_waits_for_the_completion FAIL"; do
    # shellcheck disable=SC2086
    run_case xencontrol $c
done

# ---- xeniface: the patch applies on the upstream master that the harness is built from ----
echo "=== xeniface: 05a on upstream master $BASE_XI ==="
git clone -q --no-checkout "$XENIFACE" "$TMP/xeniface_am" || exit 3
git -C "$TMP/xeniface_am" checkout -q "$BASE_XI" || exit 3
if git -C "$TMP/xeniface_am" -c user.name=verify -c user.email=verify@localhost am --keep-cr "$HERE"/patches/05a-*.patch \
        > "$TMP/xeniface_am.log" 2>&1 &&
   [ "$(git -C "$TMP/xeniface_am" rev-parse 'HEAD^{tree}')" = "$(git -C "$XENIFACE" rev-parse 'HEAD^{tree}')" ]; then
    echo "APPLY ok   05a applies with git am --keep-cr and gives the tree of the checkout"
else
    cat "$TMP/xeniface_am.log"
    echo "APPLY BAD  05a does not apply on $BASE_XI, or it gives another tree"
    status=1
fi
echo

# ---- qvm-create-windows-qube: windows/isos/mido.sh ----
for v in pre post; do
    git -C "$QVM" show "$(rev_of $v $BASE_QV):windows/isos/mido.sh" > "$TMP/mido_$v.sh" || exit 3
    printf '#!/bin/sh\nexec env VARIANT=%s-fix sh "%s" "%s" "$@"\n' "$v" "$HARN/h_mido.sh" "$TMP/mido_$v.sh" \
        > "$TMP/mido_$v"
    chmod +x "$TMP/mido_$v"
done
echo "=== mido.sh: base $BASE_QV against $(git -C "$QVM" rev-parse --short=12 HEAD) ==="
for c in "curl_status_28 FAIL" "curl_status_11 FAIL" "curl_status_22_http PASS" "curl_status_6_is_fatal PASS" \
         "curl_status_127_is_fatal PASS" "part_file_bad_resume FAIL" "part_file_http_error FAIL" \
         "part_file_empty FAIL" "part_file_kept_for_resume PASS"; do
    # shellcheck disable=SC2086
    run_case mido $c
done

# ---- syntax check with the MinGW-w64 headers: the patches add no diagnostics ----
# The projects build with CharacterSet=Unicode, and they include system headers by their Windows names, such as
# PathCch.h, which MinGW-w64 installs in lower case. alias_headers links those names on a case-sensitive file system.
alias_headers() {
    mkdir -p "$TMP/hdr"
    for name in LMaccess.h NTSecAPI.h PathCch.h Windows.h WtsApi32.h; do
        found=$(find /usr/share/mingw-w64/include /usr/x86_64-w64-mingw32/include -iname "$name" 2> /dev/null | head -1)
        [ -n "$found" ] && ln -sf "$found" "$TMP/hdr/$name"
    done
}

# mingw_check WT BASE FILE ARG...: compile FILE with -fsyntax-only at the base and at HEAD. ARG is a gcc option,
# or @DIR for an include directory inside the checkout. The patched file may have no diagnostic that the base
# file does not have. The base file has errors on MSVC-only constructs, so -Werror is not used here.
mingw_check() {
    wt=$1 base=$2 file=$3
    shift 3
    for v in pre post; do
        tree=$TMP/mingw_$v
        rm -rf "$tree"
        mkdir -p "$tree"
        git -C "$wt" archive "$(rev_of $v "$base")" | tar -x -C "$tree"
        args=""
        for a in "$@"; do
            case "$a" in
            @*) args="$args -I $tree/${a#@}" ;;
            *) args="$args $a" ;;
            esac
        done
        # shellcheck disable=SC2086
        (cd "$tree" && x86_64-w64-mingw32-gcc -fsyntax-only -Wall -Wextra -DUNICODE -D_UNICODE -I "$TMP/hdr" \
            $args "$file" 2>&1) |
            grep -E ': (error|warning|fatal error): ' | sed -E 's/^[^ ]*: //' | sort > "$TMP/mingw_$v.txt"
    done
    before=$(wc -l < "$TMP/mingw_pre.txt")
    after=$(wc -l < "$TMP/mingw_post.txt")
    if grep -q 'fatal error' "$TMP/mingw_pre.txt"; then
        printf 'MINGW skip %-48s the base file stops at a missing header\n' "$file"
    elif diff "$TMP/mingw_pre.txt" "$TMP/mingw_post.txt" | grep -q '^>'; then
        printf 'MINGW BAD  %-48s new diagnostics:\n' "$file"
        diff "$TMP/mingw_pre.txt" "$TMP/mingw_post.txt" | grep '^>' | head -5
        status=1
    else
        printf 'MINGW ok   %-48s %s diagnostics before, %s after\n' "$file" "$before" "$after"
    fi
}

if command -v x86_64-w64-mingw32-gcc > /dev/null 2>&1; then
    REPOS=${REPOS:-$WTS/../../repos}
    QDB=$REPOS/qubes-core-qubesdb/include
    VCHAN=$REPOS/qubes-core-vchan-xen/windows/include
    GUIPROTO=$REPOS/qubes-gui-common/include
    WINUTILS=$REPOS/qubes-windows-utils/include
    XENIFACEINC=$REPOS/qubes-vmm-xen-windows-pvdrivers/xeniface/include
    alias_headers
    echo "=== MinGW-w64 -fsyntax-only, base against HEAD ==="
    COREINC="-I $WINUTILS -I $QDB -I $VCHAN"
    # shellcheck disable=SC2086
    {
        mingw_check "$CORE" $BASE_CA src/qubes-rpc-services/file-receiver/unpack.c $COREINC \
            @src/qubes-rpc-services/common
        mingw_check "$CORE" $BASE_CA src/qrexec-agent/qrexec-agent.c $COREINC @src/qrexec-agent
        mingw_check "$CORE" $BASE_CA src/autologon/autologon.c $COREINC
        mingw_check "$GUI" $BASE_GA watchdog/watchdog.c $COREINC @include
        mingw_check "$GUI" $BASE_GA gui-agent/send.c $COREINC -I $GUIPROTO -I $XENIFACEINC @include @gui-agent
        mingw_check "$GUI" $BASE_GA gui-agent/vchan-handlers.c $COREINC -I $GUIPROTO -I $XENIFACEINC @include \
            @gui-agent
        mingw_check "$UTILS" $BASE_WU src/pipe-server.c @include
        mingw_check "$UTILS" $BASE_WU src/qubes-io.c @include
        mingw_check "$UTILS" $BASE_WU src/exec.c @include
        mingw_check "$XENIFACE" $BASE_XI src/xencontrol/xencontrol.c @include @src/xencontrol
    }
    echo
else
    echo "x86_64-w64-mingw32-gcc not found: the MinGW-w64 syntax check is skipped"
fi

# ---- shell syntax of mido.sh ----
echo "=== mido.sh syntax, base against HEAD ==="
for v in pre post; do
    dash -n "$TMP/mido_$v.sh" || status=1
    if command -v shellcheck > /dev/null 2>&1; then
        shellcheck -f gcc "$TMP/mido_$v.sh" 2>&1 | sed -E 's/^[^ ]*: //' | sort > "$TMP/shellcheck_$v.txt"
    fi
done
if [ -f "$TMP/shellcheck_post.txt" ]; then
    if diff "$TMP/shellcheck_pre.txt" "$TMP/shellcheck_post.txt" | grep -q '^>'; then
        echo "SHELL BAD  shellcheck reports new findings"
        status=1
    else
        echo "SHELL ok   dash -n passes and shellcheck has $(wc -l < "$TMP/shellcheck_post.txt") findings after, as before"
    fi
else
    echo "SHELL ok   dash -n passes (shellcheck is not installed)"
fi
echo

echo "=== summary ==="
cat "$TMP/results"
asexpected=$(grep -c '^RESULT ok' "$TMP/results")
echo
echo "$asexpected of $total cases gave the expected result before and after the fix"
if [ "$status" -eq 0 ]; then echo "verify.sh: OK"; else echo "verify.sh: FAILED"; fi
exit $status
