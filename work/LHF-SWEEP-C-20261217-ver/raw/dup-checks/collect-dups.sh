
set -u
cd /srv/qubes-lab
echo "date: $(date -u +%FT%TZ); tracker HEAD $(git -C tracker rev-parse --short=12 HEAD); submissions.md mtime $(stat -c %y tracker/docs/submissions.md)"
echo; echo "=== lead 1 duplicate: advisory 02/62 row 24"; grep -n "stubdom-legacy" tracker/advisories/02-outside-threat-model-worth-fixing/62-*.md
echo; echo "=== lead 6 duplicate: existing proof"; ls tracker/proofs | grep -i "handle-create"; sed -n 1,3p tracker/proofs/QubesOS__qubes-gui-daemon__handle-create-windowdata-leak/README.md; grep -n "leaked_blocks" tracker/proofs/QubesOS__qubes-gui-daemon__handle-create-windowdata-leak/README.md
echo; echo "=== lead 3 device names: earlier live run"; grep -n "NUL\|reserved" tracker/docs/uncovered-territories-coverage-2026-12-12.md | head -3; grep -n "CON\|NUL\|COM1" runs/completion-20261212/EXP-U11/covered-clean.md | head -5
echo; echo "=== known mappings"; grep -n "F3" tracker/advisories/02-outside-threat-model-worth-fixing/40-*.md | head -2; grep -n "windows-utils/pull/11" tracker/docs/submissions.md
grep -n -i "dummy-psu\|dummy_psu" tracker/advisories/02-outside-threat-model-worth-fixing/39-*.md | head -3
echo; echo "=== our submissions per component (submissions.md)"; for pat in stubdom-legacy dummy-psu core-agent-windows windows-utils qubes-core-qrexec qubes-gui-daemon; do echo "-- $pat: $(grep -c -i "$pat" tracker/docs/submissions.md) rows"; grep -i "$pat" tracker/docs/submissions.md | cut -c1-220; done
echo; echo "=== judge queue: items, held, done naming these defects"
for pat in dhcp_get_option dhcpserver qubes-psu-client get-image-rgba GetArgument qubesd_call2 load_service_config handle_create; do echo "-- $pat: $(grep -rli -- "$pat" runs/completion-20261212/JUDGE-QUEUE/items runs/completion-20261212/JUDGE-QUEUE/held runs/completion-20261212/JUDGE-QUEUE/done runs/completion-20261212/JUDGE-QUEUE/claimed 2>/dev/null | wc -l) files"; done
echo; echo "=== other lanes' leads naming these defects (excluding LHF-SWEEP-C-20261217)"
for pat in dhcp_get_option qubes-psu-client get-image-rgba GetArgument qubesd_call2 "free(user)" ; do echo "-- $pat:"; timeout 120 grep -rl --include=*.md --include=*.json -- "$pat" runs/completion-20261212/*/SUMMARY.md runs/completion-20261212/*/findings.json runs/completion-20261212/*/leads 2>/dev/null | grep -v "LHF-SWEEP-C-20261217" | head -5; done
