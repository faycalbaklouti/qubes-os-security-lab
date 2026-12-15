#!/bin/bash
. kit/lib.sh
RUN=${1:?run name}
MODE=${2:-full}
A=$LOGS/$RUN
mkdir -p "$A"
exec > "$A/progress.txt" 2>&1
echo "run $RUN ($MODE) start $(ts)"
for q in relay work vault drop; do qvm-start --skip-if-running "$P-$q"; done

{
    header
    P=$P timeout 300 bash "$K/repro-run.sh"
    echo "exit code $?"
} > "$A/regression-test.txt" 2>&1
tail -n 2 "$A/regression-test.txt"

U=$(qvm-prefs "$P-vault-remote" uuid)
{
    header
    run_case remotevm-by-uuid "$P-work" "qrexec-client-vm uuid:$U test.Where+direct"
    run_case redirect-by-uuid "$P-work" "qrexec-client-vm $P-vault-remote test.Where+uuidredir"
} > "$A/uuid-target.txt" 2>&1

if [ "$MODE" = full ]; then
    {
        header
        echo "== Calls between local qubes"
        run_case R1-local-allow "$P-work" "qrexec-client-vm $P-vault test.Where+local"
        run_case R2-local-deny "$P-work" "qrexec-client-vm $P-vault test.Where+localdeny"
        run_case R3-local-redirect "$P-work" "qrexec-client-vm $P-vault test.Where+localredir"
        run_case R4-dom0-target "$P-work" "qrexec-client-vm dom0 $WHO+local"
        run_case R5-default-target-to-dom0 "$P-work" "qrexec-client-vm @default qubes.GetDate"
        clear_incoming
        run_case R6-filecopy-local "$P-work" "qvm-copy-to-vm $P-drop $NOTE"
        show_incoming
        echo "== Disposables"
        run_case R7-default-dispvm "$P-work" "qrexec-client-vm @dispvm test.Where+dvm"
        run_case R8-named-dispvm "$P-work" "qrexec-client-vm @dispvm:$P-dvm test.Where+dvmnamed"
        echo "== RemoteVM calls that already worked"
        run_case R9-remotevm-direct "$P-work" "qrexec-client-vm $P-vault-remote test.Where+direct"
        run_case R10-remote-to-local "$P-relay" "qrexec-client-vm --source-qube=$P-work-remote $P-vault test.Where+b1"
        clear_incoming
        run_case R11-filecopy-to-remotevm "$P-work" "qvm-copy-to-vm $P-drop-remote $NOTE"
        show_incoming
    } > "$A/must-keep-working.txt" 2>&1
    echo "must-keep-working cases: $(grep -c '^### ' "$A/must-keep-working.txt")"
fi

lock_display
saver_off
gui_case "$RUN" G1-filecopy-named-remotevm "$P-drop-remote" yes "qvm-copy-to-vm $P-vault-remote $NOTE" > "$A/G1-filecopy-named-remotevm.txt" 2>&1
if [ "$MODE" = full ]; then
    gui_case "$RUN" G2-filecopy-default-target "$P-drop-remote" yes "qvm-copy $NOTE" > "$A/G2-filecopy-default-target.txt" 2>&1
    gui_case "$RUN" G4-local-ask "$P-drop" no "qrexec-client-vm $P-vault test.Where+localask" > "$A/G4-local-ask.txt" 2>&1
fi
saver_restore
unlock_display
echo "prompt windows left: [$(prompt_windows | tr '\n' ' ')]"
echo "RUN_DONE $RUN $(ts)"
