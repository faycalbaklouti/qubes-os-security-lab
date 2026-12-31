#!/bin/sh
# Pre-fix against post-fix run of every harness in harnesses/, plus the compile and syntax checks.
#
# Usage: verify.sh [WORK_DIR]
#
# WORK_DIR holds one checkout per repository with the commits of this bundle on top of the audited base
# commit (default: ../work). Set ONLY="name ..." to run only some sections.
#
# For each C harness the script cuts the functions under test out of the sources at the base commit (pre-fix) and
# at HEAD (post-fix) with git show, builds the harness once for each with gcc -Wall -Wextra -Werror and
# AddressSanitizer plus UBSan, and runs every case against both builds. A case is expected to FAIL on the pre-fix
# build and to PASS on the post-fix build, except the cases marked PASS in the lists below, which are controls and
# must pass on both. Shell harnesses and the WiX check run the same way. The script then compiles the changed C
# files with the MinGW-w64 headers (-fsyntax-only) and checks the shell scripts. The exit status is 0 only if
# every expectation holds, and the last line is then ALL CHECKS PASSED.
# rc_pre and rc_post are set in run_case with eval
# shellcheck disable=SC2154
set -u

HERE=$(cd "$(dirname "$0")" && pwd)
HARN=$HERE/harnesses
WTS=$(cd "${1:-$HERE/../work}" && pwd) || exit 2
TMP=$(mktemp -d "${TMPDIR:-/tmp}/qwt-verify.XXXXXX") || exit 2
trap 'rm -rf "$TMP"' EXIT INT TERM

BASE_WU=4bc6bebc827e
BASE_GA=e32cf3a072f7
BASE_IN=90dcb223b225
BASE_QV=03920d6662f4

UTILS=$WTS/qubes-windows-utils
GUI=$WTS/qubes-gui-agent-windows
INST=$WTS/qubes-installer-qubes-os-windows-tools
QVM=$WTS/qvm-create-windows-qube

CFLAGS="-Wall -Wextra -Werror -g -O0 -fno-omit-frame-pointer -fsanitize=address,undefined \
-fno-sanitize-recover=undefined"

status=0
total=0
: > "$TMP/results"

want() {
    [ -z "${ONLY:-}" ] || case " $ONLY " in *" $1 "*) return 0 ;; *) return 1 ;; esac
}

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

# build NAME VARIANT KEY=FILE...: harnesses/h_NAME.c with the sources that were cut out of the repositories,
# which it includes as KEY
build() {
    name=$1 variant=$2
    shift 2
    defs=""
    for kv in "$@"; do
        defs="$defs -D${kv%%=*}=\"\\\"${kv#*=}\\\"\""
    done
    # shellcheck disable=SC2086
    eval gcc $CFLAGS ${XFLAGS:-} -I"$HARN" -DVARIANT_NAME=\"\\\"$variant-fix\\\"\" $defs -o "$TMP/${name}_$variant" "$HARN/h_$name.c" || exit 3
}

# run_case NAME CASE EXPECT [ASAN_OPTIONS]
# EXPECT is FAIL when the case must fail before the fix, and PASS for a control.
run_case() {
    name=$1 case=$2 expect=$3 asan=detect_stack_use_after_return=0:${4:-detect_leaks=1}
    total=$((total + 1))
    for v in pre post; do
        out=$(ASAN_OPTIONS=$asan UBSAN_OPTIONS=print_stacktrace=0 "$TMP/${name}_$v" "$case" 2>&1)
        rc=$?
        printf '%s\n' "$out" | grep -v '^    #[0-9][0-9]* \|^$\|^=\+[0-9]*=\+$\|^Shadow\|^  0x\|^  [a-z ]*:\|^==[0-9]*==ABORTING\|SUMMARY\|^Direct leak\|^Indirect leak\|^\(  \)*[0-9a-fA-F]\{2\} ' | head -16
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
    printf 'RESULT %-3s %-40s pre-fix %-4s post-fix %-4s expected pre-fix %s\n' "$verdict" "$name/$case" \
        "$([ "$rc_pre" -eq 0 ] && echo PASS || echo FAIL)" "$([ "$rc_post" -eq 0 ] && echo PASS || echo FAIL)" "$expect" \
        | tee -a "$TMP/results"
    echo
}

echo "run: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "tools:"
echo "  $(gcc --version | head -1)"
echo "  $(python3 --version 2>&1)"
echo "  $(x86_64-w64-mingw32-gcc --version 2> /dev/null | head -1 || echo 'x86_64-w64-mingw32-gcc not found')"
echo "  $(shellcheck --version 2> /dev/null | sed -n 2p | sed 's/^/shellcheck /' || echo 'shellcheck not found')"
echo "  $(bash --version | head -1)"
echo "  $(xmllint --version 2>&1 | head -1)"
echo "checkouts (audited base, head, tree):"
show() {
    if git -C "$1" merge-base --is-ancestor "$2" HEAD; then ok=ok; else ok=BAD; status=1; fi
    printf '  %-40s %s %s %s %s\n' "$(basename "$1")" "$2" "$(git -C "$1" rev-parse --short=12 HEAD)" \
        "$(git -C "$1" rev-parse 'HEAD^{tree}')" "$ok"
}
show "$UTILS" $BASE_WU
show "$GUI" $BASE_GA
show "$INST" $BASE_IN
show "$QVM" $BASE_QV
echo

# ---- windows-utils: VchanLogger() and gui agent: XcLogger() ----
if want logger; then
    for v in pre post; do
        extract "$UTILS" "$(rev_of $v $BASE_WU)" src/vchan-common.c --fn VchanLogger > "$TMP/vchan_logger_$v.inc"
        extract "$GUI" "$(rev_of $v $BASE_GA)" gui-agent/capture.c --fn XcLogger > "$TMP/xc_logger_$v.inc"
        build logger $v "SRC_VCHAN_INC=$TMP/vchan_logger_$v.inc" "SRC_XC_INC=$TMP/xc_logger_$v.inc"
    done
    echo "=== VchanLogger() and XcLogger(): base against HEAD ==="
    for c in "vchan_percent FAIL" "xc_percent FAIL" "vchan_plain PASS" "xc_plain PASS"; do
        # shellcheck disable=SC2086
        run_case logger $c
    done
fi

# ---- windows-utils: vchan-common.c VchanSendBuffer() ----
if want vchan_send; then
    for v in pre post; do
        extract "$UTILS" "$(rev_of $v $BASE_WU)" src/vchan-common.c --fn VchanGetWriteBufferSize --fn VchanSendBuffer \
            > "$TMP/vchan_send_$v.inc"
        build vchan_send $v "SRC_INC=$TMP/vchan_send_$v.inc"
    done
    echo "=== VchanSendBuffer(): base against HEAD ==="
    for c in "fits_at_once PASS" "exact_ring_size PASS" "waits_for_space PASS" "larger_than_ring FAIL" \
             "peer_closes_while_full FAIL" "closed_vchan PASS" "zero_size_open PASS" "zero_size_closed_vchan PASS"; do
        # shellcheck disable=SC2086
        run_case vchan_send $c
    done
fi

# ---- windows-utils: exec.c ----
if want exec; then
    for v in pre post; do
        extract "$UTILS" "$(rev_of $v $BASE_WU)" src/exec.c --fn CreatePipedProcessAsUser \
            --fn CreatePublicPipeSecurityDescriptor > "$TMP/exec_$v.inc"
        build exec $v "SRC_INC=$TMP/exec_$v.inc"
    done
    echo "=== exec.c: base against HEAD ==="
    for c in "security_descriptor_alloc_fails FAIL" "security_descriptor_built PASS" \
             "security_descriptor_acl_fails PASS" "other_user_is_refused FAIL" "nobody_logged_on FAIL" \
             "logged_on_user_runs PASS"; do
        # shellcheck disable=SC2086
        run_case exec $c
    done
fi

# ---- gui agent: util.c CreatePublicAcl() ----
if want gui_acl; then
    for v in pre post; do
        extract "$GUI" "$(rev_of $v $BASE_GA)" gui-agent/util.c --fn BuildLocalSid --fn CreatePublicAcl \
            > "$TMP/gui_acl_$v.inc"
        build gui_acl $v "SRC_INC=$TMP/gui_acl_$v.inc"
    done
    echo "=== CreatePublicAcl(): base against HEAD ==="
    for c in "acl_fails FAIL" "init_descriptor_fails FAIL" "set_dacl_fails FAIL" "attributes_alloc_fails FAIL" \
             "built PASS"; do
        # shellcheck disable=SC2086
        run_case gui_acl $c
    done
fi

# ---- gui agent: vchan-handlers.c HandleKeymapNotify() ----
if want gui_keymap; then
    for v in pre post; do
        extract "$GUI" "$(rev_of $v $BASE_GA)" gui-agent/vchan-handlers.c --fn BitSet --fn IsKeyDown \
            --fn HandleKeymapNotify > "$TMP/gui_keymap_$v.inc"
        build gui_keymap $v "SRC_INC=$TMP/gui_keymap_$v.inc"
    done
    echo "=== HandleKeymapNotify(): base against HEAD ==="
    # the harness uses the entries of the modifier keys of the X11 to virtual key table
    for entry in "37 VK_LCONTROL" "50 VK_LSHIFT" "62 VK_RSHIFT" "64 VK_LMENU" "105 VK_RCONTROL" "108 VK_RMENU" \
                 "133 VK_LWIN" "134 VK_RWIN" "135 VK_APPS"; do
        # shellcheck disable=SC2086
        set -- $entry
        if git -C "$GUI" show "HEAD:gui-agent/xorg-keymap.c" | grep -q "^ */\* *$1 \*/ $2"; then
            echo "TABLE ok   xorg-keymap.c maps keycode $1 to $2"
        else
            echo "TABLE BAD  xorg-keymap.c does not map keycode $1 to $2"
            status=1
        fi
    done
    for c in "held_modifiers_stay FAIL" "stale_modifier_released PASS" "only_the_stale_one_is_released FAIL" \
             "menu_key_stays FAIL"; do
        # shellcheck disable=SC2086
        run_case gui_keymap $c
    done
fi

# ---- gui agent: vchan.c VchanSendMessage() ----
if want gui_send; then
    for v in pre post; do
        extract "$GUI" "$(rev_of $v $BASE_GA)" gui-agent/vchan.c --fn VchanSendMessage > "$TMP/gui_send_$v.inc"
        build gui_send $v "SRC_INC=$TMP/gui_send_$v.inc"
    done
    echo "=== VchanSendMessage(): base against HEAD ==="
    for c in "header_send_fails FAIL" "body_send_fails FAIL" "both_sent PASS"; do
        # shellcheck disable=SC2086
        run_case gui_send $c
    done
fi

# ---- gui agent: main.c GetWindowData(), RemoveWindow(), AddWindowsProc() ----
if want gui_windows; then
    for v in pre post; do
        extract "$GUI" "$(rev_of $v $BASE_GA)" gui-agent/main.h --struct 'typedef struct _WINDOW_DATA' \
            > "$TMP/gui_windows_hdr_$v.inc"
        extract "$GUI" "$(rev_of $v $BASE_GA)" gui-agent/main.c --fn GetWindowData --fn RemoveWindow \
            --fn AddWindowsProc > "$TMP/gui_windows_$v.inc"
        build gui_windows $v "SRC_INC=$TMP/gui_windows_$v.inc" "HDR_INC=$TMP/gui_windows_hdr_$v.inc"
    done
    echo "=== GetWindowData(), RemoveWindow(), AddWindowsProc(): base against HEAD ==="
    for c in "rejected_window_is_freed FAIL" "accepted_window_is_kept PASS" "remove_unmap_fails FAIL" \
             "remove_destroy_fails FAIL" "remove_succeeds PASS" "window_data_win32_error FAIL" \
             "window_data_hresult_error PASS" "window_data_ok PASS"; do
        # shellcheck disable=SC2086
        run_case gui_windows $c
    done
fi

# ---- windows-utils: service.c SvcSetState() ----
if want service; then
    for v in pre post; do
        extract "$UTILS" "$(rev_of $v $BASE_WU)" src/service.c --struct 'typedef struct _SERVICE_CONTEXT' \
            > "$TMP/service_hdr_$v.inc"
        extract "$UTILS" "$(rev_of $v $BASE_WU)" src/service.c --fn SvcSetState > "$TMP/service_$v.inc"
        build service $v "SRC_INC=$TMP/service_$v.inc" "HDR_INC=$TMP/service_hdr_$v.inc"
    done
    echo "=== SvcSetState(): base against HEAD ==="
    for c in "exit_code_is_reported FAIL" "running_accepts_controls PASS" "pending_accepts_nothing PASS"; do
        # shellcheck disable=SC2086
        run_case service $c
    done
fi

# ---- windows-utils: pipe-server.c ----
if want pipe_server; then
    for v in pre post; do
        extract "$UTILS" "$(rev_of $v $BASE_WU)" src/pipe-server.c --struct 'typedef struct _PIPE_CLIENT' \
            --struct 'typedef struct _PIPE_SERVER' --struct 'struct THREAD_PARAM' --fn QpsDestroy \
            --fn QpsAllocateClientId --fn QpsGetClientRaw --fn QpsGetClient --fn QpsReleaseClient \
            --fn QpsConnectClient --fn QpsDisconnectClient --fn QpsDisconnectClientInternal --fn QpsMainLoop \
            --fn QpsConnect > "$TMP/pipe_$v.inc"
        XFLAGS=-fshort-wchar build pipe_server $v "SRC_INC=$TMP/pipe_$v.inc"
    done
    echo "=== pipe-server.c: base against HEAD ==="
    for c in "log_format_destroy FAIL" "log_format_wait_named_pipe FAIL" "connect_name_with_terminator PASS" \
             "connect_name_without_terminator FAIL" "connect_bad_size FAIL" \
             "connect_write_pipe_fails FAIL" "connect_client_reference FAIL" "main_loop_pid_fails FAIL" \
             "main_loop_size_write_fails FAIL" "main_loop_name_write_fails FAIL" "main_loop_client_ok PASS"; do
        # shellcheck disable=SC2086
        run_case pipe_server $c
    done
fi

# ---- installer: install-helper.c ApproveTestSign() ----
if want install_helper; then
    for v in pre post; do
        extract "$INST" "$(rev_of $v $BASE_IN)" src/install-helper/install-helper.c --fn ApproveTestSign \
            > "$TMP/install_helper_$v.inc"
        build install_helper $v "SRC_INC=$TMP/install_helper_$v.inc"
    done
    echo "=== ApproveTestSign(): base against HEAD ==="
    for c in "inputs_are_zeroed FAIL" "key_is_the_i_key FAIL" "release_follows_the_press PASS"; do
        # shellcheck disable=SC2086
        run_case install_helper $c
    done
fi

# ---- installer: Package.wxs install sequence ----
if want wxs; then
    for v in pre post; do
        git -C "$INST" show "$(rev_of $v $BASE_IN):vs2022/installer/Package.wxs" > "$TMP/Package_$v.wxs" || exit 3
        printf '#!/bin/sh\nexec env VARIANT=%s-fix python3 "%s" "%s" "$@"\n' "$v" "$HARN/h_wxs.py" "$TMP/Package_$v.wxs" \
            > "$TMP/wxs_$v"
        chmod +x "$TMP/wxs_$v"
    done
    echo "=== Package.wxs install sequence: base against HEAD ==="
    for c in "skipped_on_uninstall FAIL" "runs_on_install PASS" "runs_on_repair PASS" \
             "other_actions_keep_conditions PASS"; do
        # shellcheck disable=SC2086
        run_case wxs $c
    done
    if xmllint --noout "$TMP/Package_post.wxs"; then
        echo "XML  ok   Package.wxs is well-formed XML"
    else
        echo "XML  BAD  Package.wxs is not well-formed XML"
        status=1
    fi
    echo
fi

# ---- qvm-create-windows-qube: the dom0 script ----
if want qvm_create; then
    for v in pre post; do
        git -C "$QVM" show "$(rev_of $v $BASE_QV):qvm-create-windows-qube" > "$TMP/qvm_create_$v.script" || exit 3
        printf '#!/bin/sh\nexec env VARIANT=%s-fix sh "%s" "%s" "$@"\n' "$v" "$HARN/h_qvm_create.sh" \
            "$TMP/qvm_create_$v.script" > "$TMP/qvm_create_$v"
        chmod +x "$TMP/qvm_create_$v"
    done
    echo "=== qvm-create-windows-qube: base against HEAD ==="
    for c in "help_exit_status FAIL" "resources_start_message FAIL" "policy_exists_while_copying PASS" \
             "policy_removed_on_success PASS" "policy_removed_after_failed_copy FAIL" \
             "policy_removed_when_terminated FAIL"; do
        # shellcheck disable=SC2086
        run_case qvm_create $c
    done
fi

# ---- qvm-create-windows-qube: tools/unpack-qwt-installer.sh ----
if want unpack_qwt; then
    for v in pre post; do
        git -C "$QVM" show "$(rev_of $v $BASE_QV):tools/unpack-qwt-installer.sh" > "$TMP/unpack_qwt_$v.script" || exit 3
        printf '#!/bin/sh\nexec env VARIANT=%s-fix sh "%s" "%s" "$@"\n' "$v" "$HARN/h_unpack_qwt.sh" \
            "$TMP/unpack_qwt_$v.script" > "$TMP/unpack_qwt_$v"
        chmod +x "$TMP/unpack_qwt_$v"
    done
    echo "=== unpack-qwt-installer.sh: base against HEAD ==="
    for c in "loop_setup_fails FAIL" "unpacks_the_installer PASS"; do
        # shellcheck disable=SC2086
        run_case unpack_qwt $c
    done
fi

# ---- syntax check with the MinGW-w64 headers: the commits add no diagnostics ----
# The projects build with CharacterSet=Unicode, and they include system headers by their Windows names, such as
# PathCch.h, which MinGW-w64 installs in lower case. alias_headers links those names on a case-sensitive file system.
alias_headers() {
    mkdir -p "$TMP/hdr"
    for name in LMaccess.h NTSecAPI.h PathCch.h Windows.h WtsApi32.h Psapi.h D3D11.h; do
        found=$(find /usr/share/mingw-w64/include /usr/x86_64-w64-mingw32/include -iname "$name" 2> /dev/null | head -1)
        [ -n "$found" ] && ln -sf "$found" "$TMP/hdr/$name"
    done
}

# mingw_check WT BASE FILE ARG...: compile FILE with -fsyntax-only at the base and at HEAD. ARG is a gcc option,
# or @DIR for an include directory inside the checkout. The file at HEAD may have no diagnostic that the file at the
# base does not have. The files have errors on MSVC-only constructs, so -Werror is not used here.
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

if want mingw; then
    if command -v x86_64-w64-mingw32-gcc > /dev/null 2>&1; then
        REPOS=${REPOS:-$WTS/../../repos}
        QDB=$REPOS/qubes-core-qubesdb/include
        VCHAN=$REPOS/qubes-core-vchan-xen/windows/include
        GUIPROTO=$REPOS/qubes-gui-common/include
        PVINC=$REPOS/qubes-vmm-xen-windows-pvdrivers/include
        XENIFACEINC=$REPOS/qubes-vmm-xen-windows-pvdrivers/xeniface/include
        alias_headers
        echo "=== MinGW-w64 -fsyntax-only, base against HEAD ==="
        # shellcheck disable=SC2086
        {
            mingw_check "$UTILS" $BASE_WU src/vchan-common.c @include -I $VCHAN -I $PVINC -I $XENIFACEINC
            mingw_check "$UTILS" $BASE_WU src/exec.c @include
            mingw_check "$UTILS" $BASE_WU src/pipe-server.c @include
            mingw_check "$UTILS" $BASE_WU src/service.c @include
            GUIINC="@include @gui-agent -I $UTILS/include -I $QDB -I $VCHAN -I $GUIPROTO -I $PVINC -I $XENIFACEINC"
            mingw_check "$GUI" $BASE_GA gui-agent/vchan.c $GUIINC
            mingw_check "$GUI" $BASE_GA gui-agent/vchan-handlers.c $GUIINC
            mingw_check "$GUI" $BASE_GA gui-agent/main.c $GUIINC
            mingw_check "$GUI" $BASE_GA gui-agent/util.c $GUIINC
            mingw_check "$GUI" $BASE_GA gui-agent/capture.c $GUIINC
            mingw_check "$INST" $BASE_IN src/install-helper/install-helper.c
        }
        echo
    else
        echo "x86_64-w64-mingw32-gcc not found: the MinGW-w64 syntax check is skipped"
    fi
fi

# ---- shell syntax and lint of the changed scripts ----
if want shell; then
    echo "=== shell scripts, base against HEAD ==="
    lint() {
        wt=$1 base=$2 file=$3 shell=$4
        for v in pre post; do
            git -C "$wt" show "$(rev_of $v "$base"):$file" > "$TMP/lint_$v.sh" || exit 3
            $shell -n "$TMP/lint_$v.sh" || status=1
            if command -v shellcheck > /dev/null 2>&1; then
                shellcheck -f gcc --external-sources "$TMP/lint_$v.sh" 2>&1 | sed -E 's/^[^ ]*: //' | sort > "$TMP/lint_$v.txt"
            fi
        done
        if [ -f "$TMP/lint_post.txt" ]; then
            if diff "$TMP/lint_pre.txt" "$TMP/lint_post.txt" | grep -q '^>'; then
                printf 'SHELL BAD  %-40s shellcheck reports new findings:\n' "$file"
                diff "$TMP/lint_pre.txt" "$TMP/lint_post.txt" | grep '^>' | head -5
                status=1
            else
                printf 'SHELL ok   %-40s %s shellcheck findings before, %s after, and %s -n passes\n' "$file" \
                    "$(wc -l < "$TMP/lint_pre.txt")" "$(wc -l < "$TMP/lint_post.txt")" "$shell"
            fi
        else
            printf 'SHELL ok   %-40s %s -n passes (shellcheck is not installed)\n' "$file" "$shell"
        fi
    }
    lint "$QVM" $BASE_QV qvm-create-windows-qube bash
    lint "$QVM" $BASE_QV tools/unpack-qwt-installer.sh bash
    echo
fi

#@@SECTIONS@@

echo "=== summary ==="
cat "$TMP/results"
asexpected=$(grep -c '^RESULT ok' "$TMP/results")
echo
echo "$asexpected of $total cases gave the expected result before and after the fix"
if [ "$status" -eq 0 ]; then echo "ALL CHECKS PASSED"; else echo "CHECKS FAILED"; fi
exit $status
