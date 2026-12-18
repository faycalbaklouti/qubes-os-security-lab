# ARCH-XORG26-20261218 lane notes

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council (read), qubes-maintainer-review (not needed: no posting) 2026-12-18T09:12:09.793Z
guide read: qubes-gui-agent-linux 2026-12-18T09:12:09.793Z
guide read: qubes-builder-archlinux 2026-12-18T09:12:09.793Z
model: anthropic/claude-opus-5-5 (PI_MODEL), writer gate: Fable unavailable at start
host: aws2 (qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636)

## Duplicate check (09:12-09:19Z)
- Ours: tracker docs/submissions.md at 83bd2b05 (06:03Z), JUDGE-QUEUE items/claimed/done/held/parked, GITHUB-SNAPSHOT INDEX (taken 08:54Z): nothing about xorg-server 26 / X-ABI; our only gui-agent-linux item is the unrelated #280 (perf).
- GitHub (anonymous): #282 open, 0 comments, 0 reviews, no cross-references; no qubes-issues issue since 10 Dec mentions xorg; X-ABI hits are the closed #7048/#7166/#7098 and open #6333; qubes-gui-agent-linux since 10 Dec: #280 (ours), #281 (vulkan, unrelated), #282; qubes-builder-archlinux: none.
- Context found: QubesOS/openqa-tests-qubesos#69 (closed): marmarek saw the module ABI errors in openQA against Arch testing (16-17 Dec) and wrote that gui-agent-linux needs a rebuild; besendorf found 26.1.0-1 advertised old ABIs; Arch fixed that in 26.1.0-2 ("dynamically define ABI provides"), -4 reached [extra] 18 Dec 01:36Z.
- Verdict: not a duplicate; #282 is the packaging fix, no issue exists.

## 2026-12-18T10:14:54.075Z issue written ahead of the GUI check
The fact sheet's GUI line describes the planned check; the item is queued only after logs/t-gui2.log confirms it. If any GUI part fails, the text is rewritten and goes through a new council round.

## Cleanup list (to do at the end)
- perf2bm: qvm-remove e2e-archxorg26-fix, -repro, -base (no lock); qvm-template remove archlinux under /root/e2e/LOCK with SWAP.log START/END and rpm -V compare; remove /root/e2e/ARCH-XORG26-20261218 (RPM 773 MB, scripts, logs already copied); no policy file left (29-e2e-archxorg26.policy removed by t-gui.sh).
- aws2 scratch: build/src, build/w43, build/wmain (git worktrees), build/mirror (s1 634 MB, s2, qubes-test), dl/ (RPM 773 MB), tmp/qdb, tmp/archive, shots/; keep logs/ and issue/ until the lane dir on aws has copies.
- Removed already: e2e-archxorg26-udd, -upd, -inspect (10:13Z).

## 2026-12-18T10:44:40.002Z final
- GUI check confirmed the issue's GUI claims (logs/t-gui2.log); the item was queued after that.
- Queue item: JUDGE-QUEUE/items/ARCH-XORG26-20261218-issue.json; proof: proof-for-publish/QubesOS__qubes-gui-agent-linux__archlinux-xorg-26-abi/.
- skills loaded (no compaction happened in this lane): qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council, from 09:11Z.
- aws2 scratch deleted: build/ (git clone, worktrees, repository copies, build outputs; packages copied to the lane dir artifacts/), shots/, render/, tmp/qdb, tmp/archive, dl/.
