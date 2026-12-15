#!/bin/bash
# usage: summarize.sh <dir with the run folders>
# One line per boot: which initrd, the extra arguments, how the run ended, and how often each marker and
# each decisive console line occurs in its serial log.
cd "$1" || exit 1
count() { tr -d '\r' < "$1/serial.log" | grep -a -c -E "$2"; }
printf '%-22s %-6s %-5s %-5s %-5s %-8s %-5s %-6s %s\n' run KS DD OEM menu started hub ended "arguments added to the default entry's"
for run in default-stock default-main default-pr43 control-notoem-stock nostick-pr43 ks-only-main ks-only-pr43 dd-only-main dd-only-pr43 dd-menu-main dd-menu-pr43 qubes-oem-main qubes-oem-pr43 menu-default-stock menu-default-pr43; do
    [ -f "$run/serial.log" ] || { echo "$run: no serial.log"; continue; }
    added=$(grep '^dom0_args=' "$run/run.info" | sed -e 's/^dom0_args=//' -e 's/inst.repo=[^ ]* plymouth.ignore-serial-consoles console=hvc0 *//')
    ended=$(grep '^ended_by=' "$run/run.info" | sed -e 's/^ended_by=//' -e 's/stop pattern seen.*/stop/')
    printf '%-22s %-6s %-5s %-5s %-5s %-8s %-5s %-6s %s\n' "$run" "$(count $run 'KS-MARKER')" "$(count $run 'DD-MARKER')" "$(count $run 'OEM-MARKER')" \
        "$(count $run 'Driver disk device selection')" "$(count $run 'anaconda [0-9.]+-[0-9]+\.fc41 for Qubes OS R4\.3 started')" \
        "$(count $run 'Please make a selection from the above')" "$ended" "${added:--}"
done
