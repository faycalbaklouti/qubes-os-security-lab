# Any qube can stall xenstore for about 30 seconds and fill dom0's disk with console logs: C `xenstored` watch-event stall, XSA-514 live-update `pad` follow-up, and unbounded `xenconsoled` logs

One transaction from any qube can stall xenstore for every other qube for about 30 seconds, as a harness built from the real `xenstored` source measured. Any qube can also fill the root file system of dom0 with console output: at the calculated rate, 12 GiB of free space is gone in about 30 minutes. A third bug, in the live-update stream, affects only upstream Xen 4.22 and `staging`, not Qubes 4.3. The Qubes maintainer declined both Qubes pull requests, so a fix has to come from upstream Xen through a point release.

None of these is a security vulnerability under the Qubes OS threat model. The stall and the disk fill are denial of service only, and no data is read or changed in another domain. Qubes doesn't classify mere denial of service as a security issue. They are still worth fixing, because one qube can hold up qube starts, device attach and new qrexec connections for every other qube.

| Status | 18 December 2026 |
|---|---|
| Rating | MEDIUM on this tracker's scale for the `xenstored` stall and the `xenconsoled` disk fill, availability only |
| Affected | C `xenstored` and `xenconsoled` in Qubes `xen` `4.19.6-7` and `xen.git` `staging` `f0afc445e945`. The `pad` bug: Xen 4.22.0 and later, and `staging`. |
| Shown by | A harness that links the real `xenstored` objects, and the real `xenconsoled` source built with sanitizers. Nothing ran against a live dom0. |
| Fix | RFC patches for `staging` and patches for Qubes 4.19.6-7 in this repository |
| Upstream | Both Qubes pull requests closed by the maintainer on 11 December 2026. RFCs on xen-devel, no replies by 17 December 2026 ([details](#upstream-response)). |
| Workaround | None for the stall. A log override for the disk fill, with a caveat ([details](#workaround)). |

## Am I affected?

Run this in dom0:

```sh
rpm -q xen-runtime                                     # 4.19.6-7 and earlier have both bugs
systemctl cat xenconsoled | grep -o -- '--log=[a-z]*'  # --log=all means guest output is logged
grep -E 'size|maxsize' /etc/logrotate.d/xen            # no output means no size limit
du -sh /var/log/xen/console; df -h /
```

## Workaround

There is no workaround for the `xenstored` stall short of shutting down the qube that causes it.

For the console logs, an override that logs only the hypervisor stops the disk fill. But `--log=hv` stops logging guest console output completely. That loses more than the size cap, which the Qubes maintainer declined because it may lose important logs. Use it only if you accept losing those logs. It wasn't tested in the lab, so first check that the `ExecStart` line matches yours:

```sh
sudo systemctl edit xenconsoled
# [Service]
# ExecStart=
# ExecStart=/usr/sbin/xenconsoled -i --log=hv --log-dir=/var/log/xen/console --replace-escape --timestamp=all
sudo systemctl restart xenconsoled
```

Adding `maxsize` to `/etc/logrotate.d/xen` only helps when `logrotate` runs, which is once a day by default, so it doesn't stop a fast flood.

## 1. `send_event()` stall in C `xenstored`

Watch events aren't counted as outstanding requests, and are charged only `len + 16` bytes of the guest's memory quota. Before checking the quota, `send_event()` scans the whole list of pending events with `memcmp()` to drop duplicates. A guest that sets many watches on its own nodes and commits one transaction that touches many nodes makes `xenstored` do a quadratic scan.

| Build | One `XS_TRANSACTION_END` (600 nodes x 127 watches) |
|---|---|
| Qubes 4.19.6-7, unpatched, `-O2` | 30,185 ms |
| `staging`, unpatched, `-O2` | 28,604 ms |
| Unpatched, hash-colliding names and tokens, `-O2` | 26,322 ms |
| v2 patch, `-O2` | 65 ms (84 ms with colliding names) |

While `xenstored` is busy, the xenstore traffic of every domain stops. That includes qube start, device attach and vchan setup, so new qrexec connections wait too. How often a guest can repeat the stall under the write-rate limiter wasn't measured.

The fix charges each queued event about 370 bytes, so the existing quota of 2.5 MiB caps a guest at about 6,900 pending events. An earlier version also added a hash table for the duplicate check. Review rejected it: the hash is DJB2, and collisions of equal length such as `"aZ"` and `"b9"` let a guest force one long chain (250 ms against 84 ms for the plain scan). v2 keeps the linear scan and relies on the cap.

The trade-off: a guest whose own nodes already use most of its memory quota now has watch events dropped sooner. dom0 and other privileged connections have no quota, so bursts from `libxl` and `qubesd` are unaffected.

## 2. XSA-514 follow-up: missing `pad` in `struct xs_state_watch_ext` (upstream only)

The struct is a `uint32_t`, three `uint16_t`, then `uint8_t data[]`. So `sizeof` is 12 but `offsetof(data)` is 10. The writer puts the path at offset 12, after two uninitialised stack bytes, and the reader takes it from offset 10. On the next live update, `xenstored` either aborts or restores watches with the wrong path and token. Any guest can register depth watches, because `XENSTORE_SERVER_FEATURE_WATCHDEPTH` is among the default features, and the administrator's next live update then trips it. The harness shows `FATAL: allocation error for read watch` on unpatched `staging`.

Watch depth shipped in Xen 4.22.0. Qubes 4.3 uses Xen 4.19 and isn't affected. Qubes also doesn't support xenstore live update at all (marmarek on `qubes-vmm-xen#229`), so this part has no Qubes impact. The fix adds the `pad` field that the migration spec already documents (`docs/designs/xenstore-migration.md`), and still reads streams written by an unfixed 4.22 `xenstored`.

## 3. Unbounded guest console logs in `xenconsoled`

Qubes 4.3.2 dom0 runs `xenconsoled --log=all --timestamp=all` on the root file system of 20 GiB. `logrotate` runs daily with weekly rotation, and there is no `size` or `maxsize` for `/etc/logrotate.d/xen`. `xenconsoled` reads up to 150 console batches per second per guest, and with timestamps each newline becomes 23 bytes on disk. A guest that writes only newlines produces about 6.74 MiB/s, so at that calculated rate 12 GiB of free space is gone in about 30 minutes.

The fix caps each log file at 64 MiB by default (`-m` or `--log-max-size=BYTES`, where `0` disables the cap). It checks the size with `fstat()` on the open file, so both `logrotate copytruncate` and a reopen on `SIGHUP` resume logging. Output to `xl console` isn't affected. The first version accepted `--log-max-size=-1`, which wrapped to 18 EiB, and made 4,096 `fstat()` calls per 2 KiB batch once capped. v2 rejects negative values and makes one call per batch.

The trade-off: once a file reaches the cap, new console output for that qube isn't logged until the file is rotated. The Qubes maintainer declined this cap for Qubes because it may lose important logs (`qubes-vmm-xen#230`).

To check a patched build, `xenconsoled --help` lists `-m, --log-max-size=BYTES`, and `xenconsoled --log-max-size=-1` exits with an error instead of starting. For `xenstored` there is no simple check for users. 

## How it was shown

A unit harness linked the real `tools/xenstored/*.c` objects with mocked Xen libraries, timed at `-O2` and under ASan and UBSan. For `xenconsoled`, the real `main.c` and `io.c` were built with `-Wall -Wextra -Werror -fsanitize=address,undefined`, plus a read-only check of the dom0 unit and `logrotate` files of Qubes 4.3.2. Nothing ran against a live dom0 `xenstored` or `xenconsoled`, and no real live update was done. The backport status of XSA-514 for stable 4.22 wasn't checked.

| Claim | Verdict of the review |
|---|---|
| `send_event()` CPU stall | Confirmed, MEDIUM (availability). Earlier figures of 47 to 82 s were ASan timings. |
| Heap growth from queued watch events (20 to 26 MiB) | Downgraded. Bounded per guest by the existing quotas and freed when events drain. Not an out-of-memory path in dom0. |
| Unaccounted reads of missing nodes inside transactions | Downgraded to a gap in quota accounting, with a ceiling of about 20 to 22 MiB per guest. Fixed in `04`. |
| `ignore_connection()` leaves delayed requests | Downgraded. Needs a live update started by the administrator. Fixed in `03`. |
| A recycled domid inherits node permissions at transaction commit | Downgraded. Qubes allocates domids sequentially and never reuses them within a boot. Upstream needs a wraparound of 32k domains with a transaction held open. Fixed in `06`. |
| `DOMID_ANY` NULL dereference | Downgraded. Only root in dom0 can reach it, through the `0600` socket. Fixed in `07`. |
| XSA-514 `pad` | Confirmed, MEDIUM, upstream 4.22 and `staging` only |
| `oxenstored` history pinned by an open transaction | Refuted under the default configuration. Upstream commit `864a269682` (2017) already trims the history every 50 ms (`conflict-max-history-seconds`), and the earlier test had stubbed that trim out. Qubes 4.3.2 runs C `xenstored` anyway. |
| `xenconsoled` disk fill | Confirmed, MEDIUM (availability) |

## <a name="upstream-response"></a>Fix and upstream

For `xenstored`, the patches are [`03`](../../patches/verified/ecosystem-xenstored-20261211/03-xen-staging-xenstored-0001-connection-reset-target-release.patch) to [`08`](../../patches/verified/ecosystem-xenstored-20261211/08-xen-staging-xenstored-0006-xs-state-watch-ext-pad-v2.patch), an RFC series for `staging`, and [`09`](../../patches/verified/ecosystem-xenstored-20261211/09-qubes-vmm-xen-4.19.6-7-xenstored-watch-event-and-ta-accounting-v2.diff), the part that a guest can reach, for Qubes 4.19.6-7. For `xenconsoled` they are [`10`](../../patches/verified/ecosystem-xenstored-20261211/10-qubes-vmm-xen-4.19.6-7-xenconsoled-log-cap-v2.diff) and [`11`](../../patches/verified/ecosystem-xenstored-20261211/11-xen-staging-xenconsoled-log-cap-v2.diff).

marmarek closed [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230), the `xenconsoled` log cap, on 11 December 2026: "This is not wanted, may cause loosing important logs. And also, please do not open minor pull request, as you are basically doing denial of service on our review." The audit acknowledged that and apologised on the pull request.

He closed [`qubes-vmm-xen#229`](https://github.com/QubesOS/qubes-vmm-xen/pull/229), the `xenstored` stall and the XSA-514 `pad`, the same day: "We don't support xenstore live update, and relevant XSA (and other) patches are pulled via point releases (on devel version, which doesn't have full security support)."

So neither fix will be carried in Qubes, and any fix would come from upstream Xen through a point release. The RFC patches went to xen-devel on 11 December 2026, and none had a reply by 17 December 2026:

- the watch-event stall, [`<179702201014.2145917.10148309666026579964@proton.me>`](https://lore.kernel.org/all/179702201014.2145917.10148309666026579964@proton.me/);
- the XSA-514 `pad`, [`<179702205200.2146249.12105238401246341791@proton.me>`](https://lore.kernel.org/all/179702205200.2146249.12105238401246341791@proton.me/);
- transaction accounting, [`<179702199546.2145845.9867698282935870140@proton.me>`](https://lore.kernel.org/all/179702199546.2145845.9867698282935870140@proton.me/);
- stale permissions, [`<179702202398.2145993.3535202037793104587@proton.me>`](https://lore.kernel.org/all/179702202398.2145993.3535202037793104587@proton.me/);
- `DOMID_ANY`, [`<179702203767.2146074.10639093054612052308@proton.me>`](https://lore.kernel.org/all/179702203767.2146074.10639093054612052308@proton.me/);
- the `xenconsoled` log cap, [`<179702206591.2146451.14048442832911466255@proton.me>`](https://lore.kernel.org/all/179702206591.2146451.14048442832911466255@proton.me/).

The six `staging` patches are an RFC series. They carry no `Signed-off-by:` line, because they come from an anonymous contributor, and a note under `---` in each asks a maintainer to take them over under their own name. `03` bundled several small fixes. It was split on 12 December 2026: its two use-after-free fixes that a guest can reach went to xen-devel as a separate RFC ([`<179706346248.2832069.3370258683460011985@proton.me>`](https://lore.kernel.org/all/179706346248.2832069.3370258683460011985@proton.me/)), and the rest was dropped ([why](../../verification/xen-recheck-2026-12-12/xenstored-bundle-03-parts-not-sent.md)). The mailed `04` to `08` and the `xenconsoled` patch each apply to `staging` `fd1959f8f6f5` on their own, and none depends on `03`. `03` to `08` apply with `git am` on `staging` `f0afc445e945`. With the warning flags of Xen the patched tree builds cleanly, with and without `-DNO_LIVE_UPDATE`, and the full harness under ASan reports nothing.

Models used: finding, patches and their review not recorded on this page, text by Claude Opus 5.5.
