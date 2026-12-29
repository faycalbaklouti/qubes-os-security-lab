#!/bin/bash
# Run the Qubes style checks on every revised message, repository branch and applied
# C tree, and keep the outputs in logs/style-checks.log.
. <workdir>/env.sh
SC=/root/.omo/agent/skills/qubes-description-quality/tools/style_check.py
L=$W/logs/style-checks.log
: > $L
run() { label=$1; shift; echo "### $label" >> $L; python3 $SC "$@" >> $L 2>&1; echo "exit=$?" >> $L; }
run "commit-msg 1019 (qubes-vmm-xen)" --kind commit-msg --repo QubesOS/qubes-vmm-xen $W/work/repo-msg-1019.txt
run "commit-msg 1021 (qubes-vmm-xen)" --kind commit-msg --repo QubesOS/qubes-vmm-xen $W/work/repo-msg-1021.txt
run "commit-msg 0022 (qubes-vmm-xen-stubdom-linux)" --kind commit-msg --repo QubesOS/qubes-vmm-xen-stubdom-linux $W/work/repo-msg-0022.txt
run "commit-msg upstream Xen RFC (Qubes-only rules expected to trip)" --kind commit-msg $W/work/upstream-commit-msg.txt
run "shape qubes-vmm-xen release4.3" --kind shape --git $W/work/qubes-vmm-xen-r43 --base origin/release4.3
run "shape qubes-vmm-xen main" --kind shape --git $W/work/qubes-vmm-xen --base origin/main
run "shape qubes-vmm-xen-stubdom-linux release4.3" --kind shape --git $W/work/stubdom-r43 --base origin/release4.3
run "shape qubes-vmm-xen-stubdom-linux main" --kind shape --git $W/work/qubes-vmm-xen-stubdom-linux --base origin/main
run "shape applied C tree xen-4.19-tree (1019+1021)" --kind shape --git $W/work/xen-4.19-tree --base stack-r43-below-1019
run "shape applied C tree xen-4.22-tree (1019+1021)" --kind shape --git $W/work/xen-4.22-tree --base stack-main-below-1019
run "shape applied C tree xen-staging (RFC)" --kind shape --git $W/work/xen-staging --base HEAD~1
grep -E '^(###|result:|WARN|FAIL|INFO tree|INFO size)' $L
