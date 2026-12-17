#!/bin/bash
cd /srv/qubes-lab/runs/completion-20261212/R44-LAB-EXP-U36-20261217/proof-for-publish/QubesOS__EXP-U36-live-verdict || exit 1
sec() { printf '\n===== %s\n' "$1"; }
sec "B5. 06-B3 log lines 20-66"
sed -n 20,66p proof-raw/06/06-B3-B-u36v.log | cut -c1-220
sec "C3. 01-B2 STATE A lines and identity readings"
grep -n "STATE \[A\|boot_id\|root source\|^qubes_dom0/vm-\|^[0-9a-f]\{8\}-[0-9a-f]\{4\}-" proof-raw/01/01-B2-B-u36v.log | cut -c1-200 | head -40
sec "D. tags and decisions around A3..A9 (both logs)"
for f in proof-raw/01/01-B1-B-u36v.log proof-raw/01/01-B2-B-u36v.log; do echo "## $f"; grep -n "STATE \[A[3-9]\]\|^    tags:\|^POLICY .*ws\|prefs: active_template\|prefs: template\|restart\|shutdown\|power=" "$f" | cut -c1-200 | head -70; done
sec "D2. whonix.NewStatus and sdwdate-gui.Connect calls with results"
for f in proof-raw/01/01-B1-B-u36v.log proof-raw/01/01-B2-B-u36v.log; do echo "## $f"; grep -n -A3 "qrexec-client-vm.*whonix.NewStatus\|qrexec-client-vm.*sdwdate-gui.Connect\b\|qrexec-client-vm.*sdwdate-gui.Connect " "$f" | cut -c1-200 | head -60; done
sec "E. item 04 QubesDB lines and the step command"
grep -n "QubesDB\|qubesdb-read" proof-raw/04/04-A-perf3bm.log | cut -c1-250 | head -20
grep -n "QubesDB\|qubesdb-read" proof-raw/plan/kit/steps/04.sh | cut -c1-300
sec "F. item 05 C states, both logs"
for f in proof-raw/05/05-A-perf3bm.log proof-raw/05/05-B-u36v.log; do echo "## $f"; grep -n "^== \|^# \|\[C[0-9]\]\|C[0-9]:\|qvm-prefs: template=\|SYSINFO\|POLICY .*@dispvm\|05-5\|dispvm:\|disp[0-9]\{3,4\}" "$f" | cut -c1-220 | head -45; done
sec "F2. verdict B on item 05"
grep -n -i "description (i)\|(i)\|part 1\|part 2\|question" verdict/B/VERDICT-GPT-B.md | cut -c1-300 | head -40
sec "G. ISO provenance of the plan image"
grep -n -i "image\|iso\|202612061907\|U34" proof-raw/plan/NEUTRAL-TEST-PLAN.md | cut -c1-300 | head -30
echo ---; grep -n -i "image\|202612061907\|U34\|PERF-855" proof-raw/00/B/NOTES.txt | cut -c1-300 | head -30
sec "H. 4.3.2 verdict labels for 01 02 06"
grep -n -i "not applicable" verdict/VERDICT-GPT.md | cut -c1-300 | head -20
sec "I. item 03 trials"
grep -c "^TRIAL" proof-raw/03/03-A-perf3bm.log; grep "^TRIAL" proof-raw/03/03-A-perf3bm.log | sed 's/hold=[0-9.]*//; s/shutdown_call=[0-9.]*s//; s/shutdown_timeout=[0-9]*//' | sort | uniq -c; grep -n "^BASELINE\|^SUMMARY\|trials" proof-raw/03/03-A-perf3bm.log | cut -c1-250 | head

