# Context for the #253 plan (16 Dec)

## Earlier tracker note (lane RESUBMIT-CODE-core-admin-linux-w2, Claude Opus 5.5, 15 Dec)

# Tracker note: dom0 keeps Linux's 1024-page xen_gntalloc limit (not sent upstream)

Status: non-security, availability only. The PR QubesOS/qubes-core-admin-linux#253 that raised the limit is withdrawn (DECISION.md); this note keeps the finding.

What breaks. dom0 loads `xen_gntalloc` with Linux's default `limit=1024` pages (4 MiB). Each dom0-to-qube qrexec-client data vchan holds 33 of them and each running qube's qubesdb-daemon 3, so about 31 concurrent dom0-to-qube calls fill the pool. Then new qubes fail to start and new dom0-to-qube calls fail. A clock qube that never answers `qubes.GetDate` piles up such calls (QubesOS/qubes-issues#11373); the cause, the unbounded wait, is addressed in QubesOS/qubes-core-admin#1016.

How to see it. In dom0: `cat /sys/module/xen_gntalloc/parameters/limit` prints `1024`. The 12 Dec run allocated 2,048 pages through `/dev/xen/gntalloc` in a Qubes OS 4.3.2 dom0: `No space left on device` with the stock package, `count=2048` with the PR's package (proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/98143e2238e05d841384e4ef3ec0c4513ac958a7/proofs/QubesOS__qubes-core-admin-linux__253/README.md).

The patch. Commit 6b501059 on the PR branch `fix/dom0-xen-gntalloc-limit` (kept): `/usr/lib/modprobe.d/00-qubes-xen-gntalloc.conf` with `options xen_gntalloc limit=65536`, a udev rule that raises 1024 to 65536 on the module's add event, a `%post` write to sysfs, and a test file.

Defects found on 15 Dec (council RCALW2-253 round 1). The udev rule and `%post` treat an administrator's explicit 1024 as unset. kmod applies options in file-name order, so the `00-` file overrides an administrator file that sorts before it, such as `00-admin.conf`. The value is set in three places. The tests check configuration strings, not the limit dom0 uses after boot. Nothing in this repository loads `xen_gntalloc` from the initramfs, so whether the modprobe.d file reaches the module at boot was not checked, and the 12 Dec run did no reboot.

What a later proposal would need. A workload that reaches the limit without a stalled clock qube (for example many concurrent dom0-to-qube calls in normal use), one place for the value (probably one modprobe.d file under /usr, [#140](https://github.com/QubesOS/qubes-core-admin-linux/pull/140)), a boot test with an initramfs rebuild, and the maintainers' view on the ceiling (other components write 2^30 at start: `qubes-gui-agent-pre.sh`, the stubdomain's `rootfs/init`).

## QubesOS/qubes-issues#11059 (user report, alex-schose, 16 Aug 2026), excerpt read on 16 Dec

"The cause is not qrexec's own limits and not grant/event-channel exhaustion. It is the C xenstored per-domain concurrent transaction quota, default 10"
"Grant / event-channel exhaustion — xen_gntalloc.limit is 1073741824, xen_gntdev.limit 65536, and strace shows both allocations succeeding before the failure."
"The dom0→VM direction — 40 concurrent dom0→VM calls gave 38/40 ok. Only VM-originated calls are affected, consistent with the allocation happening in the source qube."

## GitHub search "gntalloc" in QubesOS/qubes-issues (16 Dec 04:1x UTC, 94 hits, first 30 read by title)
Only our #11373 is about dom0's gntalloc limit. Others: #5343 (too many qrexec requests make the target domain hang, 2019), #11059 above, kernel panics and unrelated reports that mention the device.

## QubesOS/qubes-core-admin#1016 (ours), "qubes.GetDate, qvm-sync-clock: add lock and timeout [bug:mid]": open, last updated 12 Dec (GitHub snapshot of 16 Dec 03:03 UTC).
