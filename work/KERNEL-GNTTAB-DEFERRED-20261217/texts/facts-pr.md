# Fact sheet: QubesOS/qubes-linux-kernel PR

Title (commit subject plus tag): Fix race in Xen deferred grant accounting [bug:mid]

## What breaks, for whom
- Whonix qubes (seen: disposables based on whonix-workstation-18) shut down without warning. Their console log shows `WARNING: ... at gnttab_handle_deferred+0x2db/0x310` in Comm qrexec-client-v, followed by `Kernel panic - not syncing: kernel: system warned too often (kernel.warn_limit is 1)`.
- Reported on the Qubes forum since June 2026 (https://forum.qubes-os.org/t/disp-vm-random-shutdown/42310, kernels 6.18.31 and 6.18.40) and again by a user on 17 Dec 2026 with 7.3.9-1 (3 or 4 disposables in 12 hours).
- Debian and Fedora qubes log the same warning and keep running. Only qubes with kernel.warn_limit=1 panic: security-misc sets it in Whonix and Kicksecure (panic-on-oops.service).

## Cause
- gnttab_add_deferred() adds a still-mapped grant to deferred_list under gnttab_list_lock, but increments deferred_count only after releasing the lock.
- The deferred reclaim timer can run in that window: on another CPU, or on the same CPU when spin_unlock_irqrestore() lets a pending timer interrupt in. If the other domain has already unmapped the grant, the handler frees the entry and decrements first. When that empties the list, it sees -1 and its check WARN_ON(atomic64_read(&deferred_count)) fires.
- The reported dumps match: the interrupted task is in _raw_spin_unlock_irqrestore() called from gnttab_add_deferred(), and RAX, which holds the counter at the WARN_ON, is 0xffffffffffffffff.
- The warning itself is harmless; the panic comes from warn_limit=1. The code came with c04e9894846c ("xen: speed up grant-table reclaim", v6.5) and is unchanged in mainline.

## The change
- Move the increment into the critical section that adds the entry (one line moved), so the handler can never free an entry before it is counted.
- Shipped as a git format-patch file with an upstream-style description and `Fixes:` tag, added as Patch41 in kernel.spec.in.
- The same patch applies to 6.18.68 (offset -1), where the forum reports came from; on stable-6.18, Patch41 is already used, so it needs another number there.
- No fix is pending upstream that I could find; I am sending a bug report to xen-devel.

## Testing and verification (goes in the bold fold)
- System: bare-metal Qubes OS 4.3.2, Xen 4.19.6-7, dom0 kernel 6.18.66-2, KSM off. Test qubes are AppVMs from fedora-44-xfce; the peer qube runs the default 6.18.66-2 kernel.
- Packages built from this branch with kernel.spec.in, in a Fedora 41 container (gcc 14.3.1, kernel.org tarball checked against its signature). Their .config is identical to the official kernel-latest 7.3.9-1 apart from CONFIG_LOCALVERSION and CONFIG_BUILD_SALT.
- Load: a caller qube opens qrexec calls to a service in a peer qube, waits until the service answers (so the peer maps the vchan pages), then kills the caller. Its exit unmaps the vchan's 33 shared pages while the peer still maps them, so every page goes through gnttab_add_deferred().
- Without the diagnostic delay, the official 7.3.9-1 never warned: 45 minutes of that load (69,114 killed calls) and 40 minutes of normal short calls (31,132 calls, 213,457 deferred grants) gave 0 warnings. The window is a few instructions, and the reporters hit it after hours or days.
- Diagnostic builds (test-only, not in this PR) add a 20 ms udelay() right after the unlock in gnttab_add_deferred(), to widen the window. Same load, two caller qubes, 10 minutes per arm: 21 warnings without the fix, 0 with it, and 5 again with the fix reverted (counts in the fold below).
- With kernel.warn_limit=1, as in Whonix: the unfixed diagnostic build panicked after 19 s of load with `Kernel panic - not syncing: kernel: system warned too often (kernel.warn_limit is 1)`; the fixed one ran the whole 621 s (725 killed calls) with no warning.
- Normal use on the package built from the final tree (7.3.9 plus this patch): the qube starts; 100 qrexec calls between qubes and 20 from dom0 succeed; a 64 MiB qvm-copy-to-vm arrives with the same SHA-256; ping through a net qube works (50/50); killing and restarting that net qube during a 90 s ping interrupts it and it resumes (20/20 afterwards); ten terminal windows open and close (10/10); and deferred grants are still freed: with dynamic debug on, the kill load logged 924 "deferring g.e." and 924 "freeing g.e." lines, and the last "freeing" line after the windows closed says "0 remaining". The official 7.3.9-1 gave the same results with the same script.
- Killing the net qube during the ping also triggers a different, known warning (xennet_disconnect_backend in xen-netfront, QubesOS/qubes-issues#10969), on both kernels; this change doesn't touch it. Only that one warning appeared on the fixed kernel, and no grant-table warning.
- Soak: the package built from this branch ran the same 45-minute load as the unmodified kernel above: 35,467 killed calls, 1,170,404 deferred grants, 0 warnings.
- Not tested: a Whonix template (the test qubes set kernel.warn_limit=1 by hand, which is all security-misc does for this); the 6.18 package; hardware other than this one system.
- Proof page with all commands, logs and scripts: PROOF_URL

## Decisive lines for the trace folds
Fold "Before: unfixed, diagnostic delay, kernel.warn_limit=1" (from logs/P1b-panic-diag-stock/):
```
$ panic-demo.sh 7.3.9-101.fc41 20000 600 2
RESULT: caller-d2 stopped after 19 s of load
WARNING: drivers/xen/grant-table.c:549 at gnttab_handle_deferred+0x2db/0x310, CPU#0: qrexec-client-v/878
RAX: ffffffffffffffff RBX: 0000000000000282 RCX: ffff88800505ee00
Kernel panic - not syncing: kernel: system warned too often (kernel.warn_limit is 1)
```

Fold "After: fixed, same delay, kernel.warn_limit=1" (from logs/P2-panic-diag-fixed/):
```
$ panic-demo.sh 7.3.9-103.fc41 20000 600 2
RESULT: caller-d still running after 621 s of load
worker 1 iterations 362 ok 362
worker 2 iterations 363 ok 363
warn_count=0 gnttab_WARN_lines=0
```

Fold "Warning counts, 20 ms delay, two caller qubes, 600 s each": 
```
arm  caller kernel             killed calls  deferred grants  warnings
B1   unfixed (7.3.9-101)       842 + 842     27,786 + 27,786  11 + 10
B2   fixed (7.3.9-103)         730 + 732     24,090 + 24,156  0 + 0
B3   unfixed again (7.3.9-101) 689 + 689     22,737 + 22,704  3 + 2
```

Fold "Normal use on the fix build": 
```
$ regression.sh 7.3.9-104.fc41   (package built from this branch)
vm-to-vm calls ok 100/100
dom0-to-vm calls ok 20/20
32517a6943570c9310be1c128830ba100e43b031f46548ef0a358267e3d56f2c  /tmp/blob
32517a6943570c9310be1c128830ba100e43b031f46548ef0a358267e3d56f2c  /home/user/QubesIncoming/caller/blob
50 packets transmitted, 50 received, 0% packet loss, time 2505ms
435 packets transmitted, 356 received, 18.1609% packet loss, time 89978ms   (net qube killed and restarted)
20 packets transmitted, 20 received, 0% packet loss, time 3941ms
deferring lines 924 freeing lines 924 still-pending lines 0
xen:grant_table: freeing g.e. 0x1e2 (pfn 0x1dbd3), 0 remaining
windows opened and closed: 10/10
xen:grant_table: freeing g.e. 0x9e (pfn 0x1df61), 0 remaining
```

## Disclosure (last line, exactly this sentence)
Written with AI assistance: users reported the crash, Claude Opus 5.5 found the cause, wrote the patch and this text and tested it on a bare-metal Qubes OS 4.3.2 system, GPT 6.3 Astra reviewed the plan, the patch, the final tree and this text, and nothing was checked by hand.
