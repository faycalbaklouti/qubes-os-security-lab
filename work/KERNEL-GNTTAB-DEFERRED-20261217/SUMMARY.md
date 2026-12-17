# KERNEL-GNTTAB-DEFERRED-20261217: Whonix disposables panic on a false grant-table warning

## Result

The race is shown and fixed. The reported panic is a false `WARN_ON()` in `gnttab_handle_deferred()` (Linux `drivers/xen/grant-table.c`). `gnttab_add_deferred()` adds a still-mapped grant to `deferred_list` under `gnttab_list_lock`, but increments `deferred_count` only after dropping the lock. The reclaim timer can run in that window, free the entry, decrement first, find the list empty and see -1. Whonix and Kicksecure set `kernel.warn_limit=1` (security-misc `panic-on-oops.service`), which turns the warning into the reported panic. Debian qubes only log it. The fix moves the increment into the locked section (one line moved). A QubesOS/qubes-linux-kernel PR and a patchless xen-devel bug report are queued.

The race was not hit on the unmodified official 7.3.9-1 without help: 45 minutes of the kill load and 40 minutes of normal calls gave no warning. With a diagnostic 20 ms delay right after the unlock (test-only builds), the same load on two caller qubes for 10 minutes per arm gave 21 warnings unfixed, 0 fixed and 5 with the fix reverted. With `kernel.warn_limit=1` the unfixed diagnostic build panicked with the reported message after 19 s. The fixed one ran 621 s without a warning. The field traces match the race exactly: the timer in IRQ context interrupting `_raw_spin_unlock_irqrestore()` in `gnttab_add_deferred()`, with RAX holding the counter at -1. The package built from the final PR tree passes normal use (qrexec, file copy, network, net qube restart during a ping, windows) the same as the official 7.3.9-1. The fix build also ran a 45-minute soak with 0 warnings in 1,170,404 deferred grants.

## Duplicates found

No earlier fix or report of this race exists, so nothing is a duplicate.

- Upstream: `drivers/xen/grant-table.c` is byte-identical in v7.3.7 and v7.3.9, and v6.18.68 and mainline (17 Dec) have the same deferred-reclaim code. The counter, the `WARN_ON()` and the late increment all came with c04e9894846c ("xen: speed up grant-table reclaim", in v6.5, not in v6.4). No patch on xen-devel or LKML touches the increment or the warning (marc.info body searches for `gnttab_handle_deferred`, `deferred_count` and `warn_limit`; mail-archive.com). lore.kernel.org and patchwork.kernel.org answer with a proof-of-work page and were not searched directly.
- arraybolt3's upstream report: xen-devel, 15 Jul 2026, "Intermittent kernel WARN in mm.h get_page() when forcefully removing a xen_netfront interface from xenstore" (https://marc.info/?l=xen-devel&m=178408728915481), with replies from Pedro Falcato and Juergen Gross. It is a different warning, `get_page()` on a slab page in `xennet_release_tx_bufs()` when the net qube goes away, tracked as QubesOS/qubes-issues#10969. So the xen-devel item is a new thread, not a reply. The regression runs hit that netfront warning too, on both kernels, when they killed the net qube during a ping.
- Qubes forum topic 42310, "Disp VM random shutdown" (June to September 2026): the same warning in whonix-workstation-18 disposables on 6.18.31 and 6.18.40, with full traces (post 8 shows RAX=-1 and the timer interrupting `_raw_spin_unlock_irqrestore()` in `gnttab_add_deferred()`). No fix was proposed there.
- qubes-issues: no issue for this warning. #7410 and #7539 (2022) are about "still pending" logging; #10845 is a sys-net slub BUG; #10969 is the netfront warning above.
- Whonix forum (`gnttab`, `warn_limit`), Kicksecure forum (`warn_limit`), GitHub Kicksecure and Whonix organisations (`warn_limit`): nothing on this warning. The Kicksecure forum has arraybolt3's advice to drop `kernel.warn_limit=1` with the `panic-on-oops` boot parameter (topic 1798).
- Our records: nothing in `tracker/docs/submissions.md` or the JUDGE-QUEUE items, claimed, done, held and prejudge folders (checked again right before queueing). We have no open PR in QubesOS/qubes-linux-kernel (#1422, #1426 and #1427 are closed).

## Root cause and fix

- What made it more frequent with 7.3.9: nothing in the code. grant-table.c didn't change, and the same warning was reported on 6.18.31 and 6.18.40 since June. The reporter's three or four crashes in 12 hours fit a rare race under qrexec traffic. The regular sdwdate-gui `ConnectCheck` calls from a Whonix workstation are such traffic, and in the 17 Dec crash the last log line before it is one of those calls.
- Qubes sets `free_per_iteration` to 10000 in every qube (qubes-core-agent-linux `qubes-sysinit.sh`, 3bf2c379), so one timer run can drain the whole list, which is when the check runs.
- Fix: `atomic64_inc_return(&deferred_count)` moves from after `spin_unlock_irqrestore()` to right after `list_add_tail()`, inside the lock. Every listed entry is then counted before the handler can see it.
- Branch: QubesOS/qubes-linux-kernel `fix-gnttab-deferred-count`, one commit 27cbddaa3367bb87f1c9aa1d57fa8139867243e0 on main 869282ab7274c7b4f04c313398fea806e10ec51a, tree 0e92e566aeca01124adc18e71870204ef4c67a1f. It adds `0001-xen-grant-table-increment-deferred_count-under-the-l.patch` (git format-patch, upstream-style description, `Fixes: c04e9894846c`, `Link:` to the forum thread, no Signed-off-by) and `Patch41:` in kernel.spec.in. Author and committer are faycalbaklouti noreply, unsigned (the judge signs). The same patch applies to 6.18.68 with offset -1, but Patch41 is already used on stable-6.18.

## Reproduction and before/after counts

All runs were on perf3bm (bare-metal Qubes OS 4.3.2, Xen 4.19.6-7, dom0 6.18.66-2, KSM run=0, boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd). Test qubes were AppVMs from fedora-44-xfce. Every package was built from qubes-linux-kernel the way kernel.spec.in builds it, in a Fedora 41 container on the lab host (gcc 14.3.1, kernel.org tarball signature-checked), and the .config matches the official 7.3.9-1 apart from LOCALVERSION and BUILD_SALT.

| Run | Caller kernel | Load | Calls | Deferred grants | Warnings |
|---|---|---|---|---|---|
| natural, kill | 7.3.9-1 official | 3 workers, 45 min, vCPUs on one pCPU, 2 CPU hogs | 69,114 | about 2.3 million (33 per call, estimated) | 0 |
| natural, call | 7.3.9-1 official | 3 workers, 40 min, same pinning and hogs | 31,132 | 213,457 | 0 |
| smoke | 7.3.9-1 official | kill 20 s with 1 and 3 workers, call 60 s with 3 | 1,244 + 2,700 | 41,051 (kill) | 0 |
| diag 1 ms | 7.3.9-101 (unfixed + delay) | kill, 1 worker, 60 s | 634 | not counted | 0 |
| diag 5 ms | 7.3.9-101 | kill, 2 workers, 180 s | 864 | 28,512 | 1 |
| diag 20 ms | 7.3.9-101 | kill, 2 workers, 300 s | 426 | 14,058 | 3 |
| A1, 100 ms | 7.3.9-101 | kill, 4 workers, 300 s | 92 | 3,036 | 1 |
| A2, 100 ms | 7.3.9-103 (fixed + delay) | kill, 4 workers, 300 s | 92 | 3,036 | 0 |
| B1, 20 ms | 7.3.9-101 | kill, 2 workers, 600 s, two qubes | 842 + 842 | 27,786 + 27,786 | 11 + 10 |
| B2, 20 ms | 7.3.9-103 | same | 730 + 732 | 24,090 + 24,156 | 0 + 0 |
| B3, 20 ms | 7.3.9-101 (fix reverted) | same | 689 + 689 | 22,737 + 22,704 | 3 + 2 |
| P1b, warn_limit=1 | 7.3.9-101 | kill 20 ms, 2 workers | | | panicked after 19 s, "system warned too often" |
| P2, warn_limit=1 | 7.3.9-103 | kill 20 ms, 2 workers, 600 s | 725 | | 0, still running after 621 s |
| soak | 7.3.9-102 (fix, no delay) | as natural kill, 45 min | 35,467 | 1,170,404 | 0 |

All 31 warnings of the unfixed diagnostic build are `gnttab_handle_deferred+0x2db/0x310` (the offset of the 17 Dec report on 7.3.9) with RAX = 0xffffffffffffffff. In 17 of them the timer interrupts `gnttab_add_deferred()` on the same CPU, and in 14 it runs on another CPU, mostly an idle one (`scripts/check_warns.py`).

Regression list (corrected script, R1b on official 7.3.9-1 and R3 on 7.3.9-104, the final tree): qube start; 100/100 calls between qubes and 20/20 from dom0; a 64 MiB `qvm-copy-to-vm` with matching SHA-256; 50/50 pings through a net qube. Killing and restarting the net qube during a 90 s ping interrupted it and it resumed (360 of 435 and 356 of 435 answered, then 20/20). The kill load with dynamic debug logged 957 and 924 "deferring" lines, each matched by as many "freeing" lines, 0 still pending, ending at "0 remaining". Ten terminal windows opened and closed (10/10, last "freeing" line "0 remaining"). Each kernel logged one warning, the netfront one (#10969) from the net qube step, and no grant-table warning. R1 (7.3.9-1) and R2 (7.3.9-102) ran a first version of the script; the net qube ping and the window step didn't work in it, and every other step passed.

## Items queued

- `JUDGE-QUEUE/items/KERNEL-GNTTAB-DEFERRED-20261217-pr.json`: new-pr on QubesOS/qubes-linux-kernel, title "Fix race in Xen deferred grant accounting [bug:mid]", branch fix-gnttab-deferred-count onto main, head 27cbddaa, tree 0e92e566. Planned: `planned/pr-body.md`, `planned/pr-title.txt`, `planned/qubes-linux-kernel-fix-gnttab-deferred-count.bundle`.
- `JUDGE-QUEUE/items/KERNEL-GNTTAB-DEFERRED-20261217-xen-devel-report.json`: mail, new thread to xen-devel@lists.xenproject.org with Cc Juergen Gross, Stefano Stabellini and Oleksandr Tyshchenko (MAINTAINERS, XEN HYPERVISOR INTERFACE), patchless as AGENTS.md section 7 requires. Planned: `planned/xen-devel-report.txt`.
- Both are non-security. The lane context's 14 Dec stop on non-security submissions conflicts with this brief's explicit request, and both manifests say so for the judge.
- Council records: `COUNCIL/KERNEL-GNTTAB-DEFERRED-20261217` (round 1 plan, round 2 patch, round 3 shape on tree 0e92e566: ship, RESULT clean), `COUNCIL/KERNEL-GNTTAB-DEFERRED-20261217-PR` round 1 (cut and reader, clean), `COUNCIL/KERNEL-GNTTAB-DEFERRED-20261217-MAIL` round 1 (cut and reader, clean). Every round has its RESPONSES.md.

## Proof for publication

`proof-for-publish/QubesOS__qubes-linux-kernel__gnttab-deferred-count/` (77 files, 932 KB): README.md written by Claude Opus 5.5, the PR commit and both patches, every script that ran, and every run's logs. Lab names are mapped to roles (caller, peer, netqube, testhost); no public IPs, keys or tokens; no path matches the tracker's .gitignore; every README link resolves. Both texts have PROOF_URL once, for the publisher. The raw, unscrubbed run logs are in `logs/raw-runs-perf3bm.tgz` in this lane dir (internal only).

## Note for the user

`NOTE-FOR-USER.md`: four sentences (cause, the dom0 `kernelopts ... panic-on-oops=0` workaround and what it gives up, the fix on its way) plus the disclosure. Replace PR_LINK and REPORT_LINK with the PR and mail links once they exist. The workaround's mechanism was checked with security-misc's own script and unit (3e4f1dae) in a throwaway standalone qube: `kernel.warn_limit` was 1 without the option and 0 with it, and the service did not run. It was not checked in a Whonix template.

## Host changes and cleanup

- perf3bm: nine throwaway qubes (`e2e-gnttab-*`), the policy file `/etc/qubes/policy.d/30-e2e-gnttab.policy`, and five sets of VM kernel packages, added under /root/e2e/LOCK and logged in SWAP.log: kernel-latest 7.3.9-1 official, plus 101, 102, 103 and 104 built here. The window checks took /root/e2e/LOCK.display and started a `qubes-guid` for the caller on the real display. Everything is removed (0 qubes, 0 packages, vm-kernels back to 6.18.51-1 and 6.18.66-2, default_kernel 6.18.66-2 unchanged, lane folder deleted). `rpm -V` of kernel-qubes-vm, qubes-core-dom0 and qubes-kernel-vm-support shows only `.M` on /var/run/qubes, a runtime directory this lane never touched; PERF-855-BEN's END line of 16 Dec shows rpm -V exit=1 as well. A NOTE line in SWAP.log says so.
- aws (lab host): podman was installed with apt to build in a Fedora 41 container and stays installed. The build tree /srv/qubes-lab/kbuild-gnttab-20261217 (8.9 GB) and every image are removed.
- aws2: scratch only, the package copies removed.

## Incidents

- I overwrote two scripts on disk while a copy of them was running (`build-variant.sh` during the diag-stock build, `diag-arm.sh` during arm A2). Bash reads scripts as it goes, so each run's last steps failed. The diag-stock build's checksums and arm A2's dmesg capture were done by hand from the same build and boot, with a NOTE line in each log. From then on, scripts were replaced only by rename.
- The first stock panic demo (P1) didn't start its load: `qvm-run` appends `; exit` after a trailing `&`. It shows nothing and was rerun as P1b on another qube. The same quoting error disabled the background ping of the net qube step in R1 and R2. The corrected script ran as R3 and R1b.
- The window step of R1 and R2 had no GUI daemon, because the test host's dom0 session runs no `qvm-start-daemon`. The corrected script starts a `qubes-guid` for the caller under the display lock.
- The 45-minute natural `kill` run used an older `counters.sh` whose kprobe filter matched nothing, so its deferral count is estimated (33 per call, as counted in the shorter runs). Its vCPU pinning took effect 49 s after the start, because the script first named a CPU that is offline with SMT off.
- rpm refused release 102 next to 103 ("newer version installed"). The first attempt installed nothing and was retried with `--oldpackage`, with a NOTE line in SWAP.log.
- Two of my remote shell commands were garbled by JS template interpolation (`${...}` in a JS string). One fed the regression script's text into a dom0 shell, which stopped at a syntax error. The qubesd journal, the qube states, the policy file, SWAP.log and the dom0 journal for that minute showed no effect.

## Model record

| Step | Model | Source |
|---|---|---|
| Duplicate search, source analysis, root cause | anthropic/claude-opus-5-5 | this lane's transcript: all assistant messages from `claude-opus-5-5`, no refusal fallback |
| Reproduction scripts, diagnostic patches, package builds, all lab runs | anthropic/claude-opus-5-5 | same |
| Patch, its description, the qubes-linux-kernel commit | anthropic/claude-opus-5-5 | same |
| Plan critique (round 1), patch critique (round 2), shape review of tree 0e92e566 (round 3) | openai/gpt-6.3-astra | COUNCIL/KERNEL-GNTTAB-DEFERRED-20261217 SUMMARY.md, "actual: gpt-6.3-astra" |
| xen-devel report text | claude-opus-5-5 via /srv/lanes/prose_writer.py (clean context), then three edits for the style check and after the cut by this lane | /srv/prose-writer/KERNEL-GNTTAB-DEFERRED-20261217-MAIL/MODEL.txt |
| PR description text | claude-opus-5-5 via /srv/lanes/prose_writer.py, then corrections before the cut by this lane; the final text is the cut text | /srv/prose-writer/KERNEL-GNTTAB-DEFERRED-20261217-PR/MODEL.txt |
| Cut pass and reader test of both texts | openai/gpt-6.3-astra | COUNCIL/KERNEL-GNTTAB-DEFERRED-20261217-MAIL and -PR round 1 |
| Proof README, NOTE-FOR-USER.md, SUMMARY.md | anthropic/claude-opus-5-5 | this lane |

Nothing was checked by hand.

## Style-check warnings and their answers

- Linux patch description (`--kind commit-msg`): WARN issue-ref on `Fixes: c04e9894846c`. It is the Linux `Fixes:` trailer, which Linux requires; the warning is about Qubes issue lines.
- qubes-linux-kernel commit message (`--kind commit-msg`) and the branch (`--kind shape`, tree 0e92e566): 0 failures, 0 warnings.
- PR body (`--kind pr-body`): 0 failures, 2 warnings. T6 flags "The patch description explains how the crash dumps match this race"; the sentence points the maintainer to where the dump analysis is, and the council reader asked about exactly that. S6 flags the disclosure sentence, which the checker requires on one line.
- xen-devel report (`--kind mail`): 0 failures, 1 warning, S6 on the same kind of one-line disclosure.
- Proof README (`--kind issue`): 0 failures, 16 warnings. 13 are W11 identifier density: the proof page has to name the functions, variables, files and log names a reviewer must find. One is models-line, since this is the proof page, where the per-step model line belongs. Two are S6 on the model line and the disclosure, each one sentence by format.
- NOTE-FOR-USER.md (`--kind comment`): 0 failures, 0 warnings.

## For the orchestrator

- The netfront warning (#10969) also panics Whonix qubes when their net qube goes away during traffic. It is a separate bug and needs no action from this lane. The 12 Dec xen-devel/netdev thread "[PATCH net 1/2] xen-netfront: don't free a TX skb ..." may be the fix for it (unverified: I only saw its subject in a marc.info search).
- If the xen-devel report goes out before the PR, the PR judge may add its link after "I found no fix pending upstream." (noted in the PR manifest).
