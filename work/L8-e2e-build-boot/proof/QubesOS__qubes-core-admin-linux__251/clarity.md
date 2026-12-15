# Clarity judgement: QubesOS/qubes-core-admin-linux#251

Live state checked 12 Dec: open, ready, head `f2ca1b27a3ac`, no comments or reviews. The live body is the short harness-only version (no live reboot proof yet). Diff is 3 lines in `dracut/modules.d/90qubes-pciback/qubes-pciback.sh` (`getarg` -> `getargs | grep -vxF rd.qubes.hide_pci`, newlines joined with commas).

## Verdict
The planned body is the right shape: the point is clear in the first two lines, the table shows the result at a glance, and the before/after traces are folded. It needed factual fixes in the table and a few restored caveats before it is PATCHed. The fixed version is in `QubesOS__qubes-core-admin-linux__251.final-body.md`.

## Table vs raw logs at c65497103b47
- Baseline `00:03.0` = `pciback`: **not backed**. The baseline step only ran `lspci` for 00:1f.2/00:1f.3, and there's no baseline dmesg. Now "not queried".
- Baseline non-hidden devices = `bochs-drm`, `virtio-pci`: **not backed**. 00:01.0/02.0/04.0 were only queried in the after run. Now "not queried".
- Stock non-hidden devices: the planned body correctly says "not queried". The tracker proof README claims `bochs-drm`/`virtio-pci` for stock, which the log doesn't back. That's a tracker fix for the orchestrator; nothing upstream uses it.
- Stock `00:03.0` = `pciback`: backed by the dmesg `seizing device` line only (no lspci). The cell now says "(from `dmesg`)", and the same goes for the after cell.
- The other cells match the lspci and dmesg lines. I dropped the repeated "(xen_pciback: seizing device)" from the cells because it was noise.

## Other fixes
- Behaviour change: "an invalid BDF ... makes the script die" goes back to the live wording, "an invalid one makes the script `die`". The `die` can come from the regex check or from `resolve_dev`, not only from a bad BDF.
- Harness paragraph: the planned wording lost "Fedora 41, as in dom0", "running the `cmdline` hook against a fake `/sys/bus/pci`", which cases are unchanged, and "shellcheck reports nothing new" (it had only "plus shellcheck"). The live wording is restored.
- Merge note: the planned body dropped "which touch other parts of the same file". Restored.
- Untested scope: the planned body named only bare-metal. Added that the comma-separated form was not part of the live reboot (the proof README says so) and is covered only by the harness.
- The one 60-word "Tested end to end" sentence is split into three. "KSM on at L0" now reads "KSM on at the host level".
- Folds: the "Regression" fold was the same after run, and it held the decisive `pciback 0000:00:1f.2: seizing device` line. I merged it into the After fold, so there's one fold per run (before, after).
- Removed lab reboot-harness lines (`>>> Triggering dom0 reboot (com1 offset=...)`, `sent`, `typed after N s`, `REBOOT_DOM0_READY`) and replaced them with an omission marker. Every other trace line was checked verbatim against the raw logs.
- Kept: versions, KSM disclosure, dracut 103/107 scope, R4.3/#233/#166, the tracker URL at c65497103b47, `Fixes QubesOS/qubes-issues#11359`, and `Written with AI assistance.` as the last line. No bold bullets, no em dashes. The two folds are balanced and the body is 11.8 KB.
