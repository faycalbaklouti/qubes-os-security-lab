# PLAN: KERNEL-GNTTAB-DEFERRED-20261217 (writer: Claude Opus 5.5)

## Problem

gnttab_add_deferred() (drivers/xen/grant-table.c) adds a still-mapped grant to deferred_list under gnttab_list_lock but increments deferred_count only after unlocking. The deferred timer can run in between (another CPU, or the same CPU when the irqrestore delivers a pending timer interrupt), free the entry, decrement first and hit WARN_ON(atomic64_read(&deferred_count)) with the counter at -1. Whonix and Kicksecure qubes set kernel.warn_limit=1 (security-misc panic-on-oops.service), so this false warning panics them. Users report Whonix disposables vanishing since June 2026 (forum 42310, kernels 6.18.31 and 6.18.40) and again on 17 Dec with 7.3.9; Comm is qrexec-client-v and the interrupted task sits in _raw_spin_unlock_irqrestore() called from gnttab_add_deferred(), RAX=-1.

## Code options

- A. Move the increment into the critical section that adds the entry (2-line move). Every listed entry is counted before the handler can see it; the handler decrements only entries it took off the list, so the counter is 0 when it finds the list empty. No new state, no new lock.
- B. Weaken or drop the WARN_ON (for example WARN_ON(count > 0)). Hides the window, keeps a wrong transient counter (pr_debug "remaining" prints 2^64-1) and removes a useful sanity check.
- C. Make deferred_count a plain counter protected by gnttab_list_lock everywhere (decrement under the lock too). Larger diff in the timer loop; atomic64 already gives atomicity, only the ordering against the list is wrong.
- D. Leave the kernel and change Whonix (stop panicking on warnings). Not the cause; Whonix chose warn_limit=1 on purpose and the accounting is the bug.

Maintainers' likely preference: A. It changes the owner of the state (the only place that adds entries) with the smallest diff. Qubes carries such Xen-side fixes as git format-patch files with a PatchN: line and a short commit body (6e12581 "Fix rare deadlock on early xenbus device hotplug", body "See patch description for details."; 23a3136 xe fix). The qubes-linux-kernel guide says patches go into kernel.spec.in as PatchN, not series.conf, and bug-fix PRs never touch version or rel.

## Packaging options

- 1. Patch file plus `Patch41:` after `Patch40:` in kernel.spec.in. Chosen (repository convention, guide C0.0).
- 2. No Qubes PR, upstream only. Users keep crashing until a stable release; Qubes has carried Xen fixes before upstream (6e12581).

## Texts

- PR (QubesOS/qubes-linux-kernel, new-pr): title "Fix rare spurious WARN in deferred grant reclaim [bug:mid]". Visible: what breaks and for whom first (Whonix and Kicksecure qubes panic at random), cause in one sentence, fix in one sentence. Bold Testing and verification spoiler: built as shipped, live runs on a bare-metal Qubes OS 4.3.2 host, three arms, must-keep-working list, proof link. Plain folds with the decisive lines. Disclosure sentence last with models.
- Upstream: patchless bug report to xen-devel, Cc Juergen Gross, Stefano Stabellini, Oleksandr Tyshchenko. arraybolt3's xen-devel thread (15 Jul, get_page() WARN in xennet_release_tx_bufs, qubes-issues#10969) is a different bug, so a new thread. Content: what breaks and for whom, the race, the fix in words, proof link; no diff (AGENTS.md section 7).
- Kind and priority: bug, not sec (a crash of the qube itself, not a boundary break an attacker controls; DoS-only is not security under the Qubes threat model). Priority mid: several users, disposables lose their work, a workaround exists, not a regression of the 7.3.9 update (the same WARN is in 6.18.31 reports).

## Rule tension to flag

The lane context says non-security submissions are stopped (14 Dec) and keeps non-security Linux and Xen bugs in the tracker. This brief explicitly asks for the PR and the upstream report. Plan: prepare both, queue them, and say so in each item's notes so the judge decides.

## Verification plan

Bare-metal perf3bm (Qubes OS 4.3.2, Xen 4.19.6-7, KSM off), throwaway qubes e2e-gnttab-src/dst. Arms: official 7.3.9-1 under qrexec teardown load (natural); diagnostic builds with an optional udelay() right after the unlock, without and with the fix (window widened, labelled diagnostic); kernel.warn_limit=1 to show the panic and its absence. Must keep working: qube start, qrexec calls, qvm-copy file copy, network through a netvm, netvm restart while connected, deferred frees still completing (dynamic debug "freeing g.e." lines back to 0 remaining).

## Decision

Round 1 (GPT 6.3 Astra) chose A with packaging 1. Changes taken from it: a clean fix build as shipped with the same load as the base (three arms), the diagnostic pair kept separate; observed crashes named as Whonix only; the narrower invariant sentence; title "Fix race in Xen deferred grant accounting"; recipients checked against MAINTAINERS. Queueing stays as the brief asks, with the non-security rule tension stated in each item's notes (RESPONSES.md, point 2).
