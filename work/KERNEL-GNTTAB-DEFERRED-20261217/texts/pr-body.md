Whonix disposables sometimes shut down without warning. Their console shows a warning in gnttab_handle_deferred() followed by a panic, because security-misc sets kernel.warn_limit=1. Debian and Fedora qubes log the same warning and keep running. Users have reported it on the forum since June 2026 with 6.18 kernels (https://forum.qubes-os.org/t/disp-vm-random-shutdown/42310), and again on 17 December with 7.3.9.

gnttab_add_deferred() counts a deferred grant only after it releases the list lock. In that window the reclaim timer can free the new entry first and see the counter at -1, and its sanity check then warns. Counting the grant before the lock is released closes the window. The patch description covers the race and how the crash dumps match it.

The bug came in with c04e9894846c ("xen: speed up grant-table reclaim", v6.5) and is still in mainline. I found no fix pending upstream. The patch also applies to 6.18 (offset -1), but Patch41 is already used on stable-6.18, so a backport there needs another number.

<details><summary><strong>Testing and verification</strong></summary>

I tested on bare-metal Qubes OS 4.3.2, using packages built from this branch and test qubes based on fedora-44-xfce. The load kills a qrexec client while the peer qube still maps its vchan pages, so every page goes through gnttab_add_deferred(). The window is only a few instructions, and the official 7.3.9-1 never warned in 45 minutes of this load. To make the race reproducible, I used test-only builds that add a 20 ms delay after the unlock. In three 10-minute arms on two qubes, that gave 21 warnings without the fix, none with it, and 5 with the fix reverted. With the delay and kernel.warn_limit=1, as in Whonix, the unfixed kernel panicked after 19 s, and the fixed one ran for 621 s without a warning. On the fixed package, normal use works as it does on 7.3.9-1: qrexec calls, qvm-copy-to-vm, a net qube restart and terminal windows. Deferred grants are still freed, and a 45-minute soak gave no warnings. Killing the net qube during a ping also triggers the netfront warning of QubesOS/qubes-issues#10969, on both kernels; this change doesn't touch it. I did not test a Whonix template, the 6.18 package, or any other hardware. Proof: PROOF_URL

</details>

<details><summary>Before: unfixed, diagnostic delay, kernel.warn_limit=1</summary>

```
$ panic-demo.sh 7.3.9-101.fc41 20000 600 2
RESULT: caller-d2 stopped after 19 s of load
WARNING: drivers/xen/grant-table.c:549 at gnttab_handle_deferred+0x2db/0x310, CPU#0: qrexec-client-v/878
RAX: ffffffffffffffff RBX: 0000000000000282 RCX: ffff88800505ee00
Kernel panic - not syncing: kernel: system warned too often (kernel.warn_limit is 1)
```

</details>

<details><summary>After: fixed, same delay, kernel.warn_limit=1</summary>

```
$ panic-demo.sh 7.3.9-103.fc41 20000 600 2
RESULT: caller-d still running after 621 s of load
worker 1 iterations 362 ok 362
worker 2 iterations 363 ok 363
warn_count=0 gnttab_WARN_lines=0
```

</details>

<details><summary>Warning counts, 20 ms delay, two caller qubes, 600 s each</summary>

```
arm  caller kernel             killed calls  deferred grants  warnings
B1   unfixed (7.3.9-101)       842 + 842     27,786 + 27,786  11 + 10
B2   fixed (7.3.9-103)         730 + 732     24,090 + 24,156  0 + 0
B3   unfixed again (7.3.9-101) 689 + 689     22,737 + 22,704  3 + 2
```

</details>

<details><summary>Normal use on the fix build</summary>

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

</details>

Written with AI assistance: users reported the crash, Claude Opus 5.5 found the cause, wrote the patch and this text and tested it on a bare-metal Qubes OS 4.3.2 system, GPT 6.3 Astra reviewed the plan, the patch, the final tree and this text, and nothing was checked by hand.
