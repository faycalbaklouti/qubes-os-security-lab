#!/bin/bash
R=/srv/qubes-lab/runs/completion-20261212
T=/srv/qubes-lab/tracker
echo "== host"; hostname; cat /proc/sys/kernel/random/boot_id; date -u
echo "== finding-01 tree"; cd $R/EXP-U56/finding-01 && find . -maxdepth 3 | sort | head -150
echo "== ver tree"; cd $R/EXP-U56-ver && find . -maxdepth 4 | sort | head -150
echo "== JUDGE-QUEUE listing matches"; for d in items claimed done held; do ls $R/JUDGE-QUEUE/$d 2>/dev/null | grep -i -E 'u56|fred|eretu' | sed "s|^|$d/|"; done
echo "== JUDGE-QUEUE content matches"; grep -r -l -i -E 'eretu|handle_eretu_event|fred_info|EXP-U56' $R/JUDGE-QUEUE 2>/dev/null | head -20
echo "== tracker head"; git -C $T log -1 --format='%H %cI' 2>&1
echo "== submissions.md matches"; grep -n -i -E 'eretu|handle_eretu|fred' $T/docs/submissions.md | head -20
echo "== tracker tree matches"; grep -r -l -i -E 'eretu|handle_eretu_event|fred_info|cpu_regs_fred' $T 2>/dev/null | grep -v '/.git/' | head -20
echo "== other lanes mentioning handle_eretu_event"; grep -l -i -E 'handle_eretu_event' $R/*/SUMMARY.md $R/*/PLAN.md 2>/dev/null | head -20
echo "== repos with xen"; ls /srv/qubes-lab/repos | grep -i -E '^xen|xen$|vmm-xen' ; for d in /srv/qubes-lab/repos/xen /srv/qubes-lab/repos/xen.git; do [ -d $d ] && git -C $d log -1 --format='%H %cI %s' && git -C $d remote -v | head -2 && git -C $d branch -a 2>/dev/null | head; done
echo "== EXP-U33-F01-FABLE"; ls -la $R/EXP-U33-F01-FABLE 2>&1 | head -40
echo "== queue items mentioning EXP-U33-F01"; ls $R/JUDGE-QUEUE/*/ 2>/dev/null | grep -i 'U33-F01' ; grep -r -l 'EXP-U33-F01' $R/JUDGE-QUEUE 2>/dev/null | head
echo "== mail-kind queue items (recent)"; grep -l '"kind": *"mail"' $R/JUDGE-QUEUE/*/*.json 2>/dev/null | xargs -r ls -t 2>/dev/null | head -8
