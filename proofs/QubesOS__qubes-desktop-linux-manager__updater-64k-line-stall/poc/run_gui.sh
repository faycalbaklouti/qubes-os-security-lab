#!/bin/bash
set -u
L=/root/e2e/testrun-two
V=/var/tmp/testrun-two
SA=test-standalone-sa
TM=test-template-tmpl
export DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0

setmode() {
    qvm-run --nogui --pass-io -u root "$1" "printf '%s\n' $2 > /root/test_mode" < /dev/null
}

arm() {
    local name=$1 gui=$2 cli=$3 samode=$4 log="$L/logs/gui_$1.log"
    setmode "$SA" "$samode"
    setmode "$TM" ok
    {
        echo "== $name gui=$gui cli=$cli sa_mode=$samode tm_mode=ok $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
        if [ "$gui" = main ]; then
            PYTHONPATH="$V/dlm-main:$V/admin-client-main" PATH="$V/bin-$cli:$PATH" \
                timeout 600 python3 "$V/gui_harness.py" main "$SA,$TM"
        else
            env -u PYTHONPATH PATH="$V/bin-$cli:$PATH" \
                timeout 600 python3 "$V/gui_harness.py" stock "$SA,$TM"
        fi
        echo "harness_exit=$?"
    } > "$log" 2>&1
    grep -E '^(== |RESULT|ROW|harness_exit|qui:|ValueError|LimitOverrunError)' "$log" | cut -c1-240
}

arm G1_main_gui_main_cli_long64k main main long64k
arm G2_main_gui_main_cli_ok main main ok
arm G3_stock_gui_stock_cli_long64k stock stock long64k
arm G4_main_gui_stock_cli_long64k main stock long64k
