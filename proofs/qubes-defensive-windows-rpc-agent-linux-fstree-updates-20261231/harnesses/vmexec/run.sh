#!/bin/bash
# Run the real VMExec.ps1 and VMExec-Decode.ps1 under PowerShell for Linux.
# Usage: run.sh <core-agent-windows tree> <core-agent-linux tree> <workdir>
# PWSH names the pwsh binary (default: pwsh from PATH, else a portable copy in a standard location).
# Windows is modelled by a cmd.exe shim that runs "cmd.exe /c STRING" with sh.
# Exit status: number of failed cases.
set -u
SRC="${1:?windows tree}"
LINUX="${2:?linux tree}"
WORK="$(realpath -m "${3:?workdir}")"
SRC="$(realpath "$SRC")"
LINUX="$(realpath "$LINUX")"
if [ -z "${PWSH:-}" ]; then
    PWSH=pwsh
    if ! command -v pwsh >/dev/null; then
        for p in /opt/microsoft/powershell/7/pwsh /tmp/pwsh7/pwsh/pwsh /tmp/pwsh-7.4/pwsh; do
            if [ -x "$p" ]; then PWSH="$p"; break; fi
        done
    fi
fi
HERE="$(cd "$(dirname "$0")" && pwd)"

rm -rf "$WORK"
mkdir -p "$WORK/home" "$WORK/bin" "$WORK/tools/qubes-rpc-services" "$WORK/cwd"
cp "$SRC/src/qubes-rpc-services/VMExec.ps1" "$SRC/src/qubes-rpc-services/VMExec-Decode.ps1" \
    "$WORK/tools/qubes-rpc-services/"
printf '#!/bin/sh\n[ "$1" = "/c" ] && shift\nexec sh -c "$*"\n' > "$WORK/bin/cmd.exe"
chmod +x "$WORK/bin/cmd.exe"

export HOME="$WORK/home" DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1 \
    POWERSHELL_TELEMETRY_OPTOUT=1 DOTNET_CLI_TELEMETRY_OPTOUT=1 \
    QUBES_TOOLS="$WORK/tools" PATH="$WORK/bin:$PATH"

fail=0
ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fail=$((fail + 1)); }

# Decoder against the Linux decoder (qubesagent/vmexec.py)
while IFS= read -r arg; do
    want="$(PYTHONPATH="$LINUX" python3 -c '
import sys
from qubesagent.vmexec import decode, DecodeError
try:
    print(decode(sys.argv[1])[0].hex())
except DecodeError:
    print("error")
' "$arg")"
    got="$("$PWSH" -NoProfile -NonInteractive -File "$HERE/decode-one.ps1" "$arg" 2>&1 | tr -d '\r')"
    if [ "$got" = "$want" ]; then ok "decode '$arg' -> ${want:-empty}"; else bad "decode '$arg': Linux decoder gives '$want', VMExec-Decode gives '$got'"; fi
done < "$HERE/decode-vectors.txt"

# Escapes that are not valid UTF-8 cannot become Windows arguments
got="$("$PWSH" -NoProfile -NonInteractive -File "$HERE/decode-one.ps1" "-C3" 2>&1)"
if [ "$got" = "error" ]; then ok "decode '-C3' (invalid UTF-8) is refused"; else bad "decode '-C3' gives '$got'"; fi

# run ARG... : run VMExec.ps1 with stdin from /dev/null, set OUT, ERR and RC
run() {
    (cd "$WORK/cwd" && "$PWSH" -NoProfile -NonInteractive -File "$QUBES_TOOLS/qubes-rpc-services/VMExec.ps1" "$@" </dev/null >"$WORK/out" 2>"$WORK/err")
    RC=$?
    OUT="$(cat "$WORK/out")"
}

rm -f "$WORK/cwd/MARK"
run 'echo+hi-20-26-26-20touch-20MARK'
if [ -e "$WORK/cwd/MARK" ]; then bad "'&&' inside an argument ran a second command"; else ok "'&&' inside an argument stays an argument"; fi
if [ "$OUT" = 'hi && touch MARK' ]; then ok "echo printed the argument as it is"; else bad "echo printed '$OUT'"; fi

run 'printf+-5B-25s-5D-0A+a-20b+c'
if [ "$OUT" = $'[a b]\n[c]' ]; then ok "an argument with a space stays one argument"; else bad "printf printed '$OUT'"; fi

run 'sh+--c+exit-203'
if [ "$RC" = 3 ]; then ok "exit status 3 is passed on"; else bad "exit status is $RC, not 3"; fi

rm -f "$WORK/cwd/MARK2"
run 'Write--Output+hi'
if [ -z "$OUT" ] && [ "$RC" != 0 ]; then ok "a cmdlet name is refused"; else bad "a cmdlet ran: '$OUT' (status $RC)"; fi
run 'iex+-27touch-20MARK2-27'
if [ -e "$WORK/cwd/MARK2" ]; then bad "the iex alias evaluated an argument"; else ok "the iex alias is refused"; fi

run 'no-such-program-20arg'
if [ "$RC" != 0 ]; then ok "an unknown program fails"; else bad "an unknown program gave status 0"; fi

run 'a-b'
if [ "$RC" != 0 ] && grep -q "'-' can be used only" "$WORK/err"; then ok "a lone '-' is refused"; else bad "a lone '-' ran (status $RC)"; fi

# The program name is a literal name: no wildcard, no option of Get-Command
printf '#!/bin/sh\ntouch MARK3\n' > "$WORK/bin/decoy"
chmod +x "$WORK/bin/decoy"
rm -f "$WORK/cwd/MARK3"
run '-2A'
if [ ! -e "$WORK/cwd/MARK3" ] && [ "$RC" != 0 ] && grep -q 'is not an executable' "$WORK/err"; then ok "a name with '*' matches no program"; else bad "'*' ran a program (status $RC)"; fi
run 'dec-3Fy'
if [ ! -e "$WORK/cwd/MARK3" ] && [ "$RC" != 0 ] && grep -q 'is not an executable' "$WORK/err"; then ok "a name with '?' matches no program"; else bad "'?' ran a program (status $RC)"; fi
run '-2DSyntax'
if [ "$RC" != 0 ] && grep -q 'is not an executable' "$WORK/err" && ! grep -q 'ParameterBinding' "$WORK/err"; then ok "a name that starts with '-' is not an option of Get-Command"; else bad "'-Syntax' gave status $RC: $(cat "$WORK/err")"; fi

# No argument at all
run
if [ "$RC" != 0 ] && grep -q 'No program given' "$WORK/err" && ! grep -q 'NullReference' "$WORK/err"; then ok "no argument is refused cleanly"; else bad "no argument gave status $RC: $(cat "$WORK/err")"; fi

echo "failed cases: $fail"
exit "$fail"
