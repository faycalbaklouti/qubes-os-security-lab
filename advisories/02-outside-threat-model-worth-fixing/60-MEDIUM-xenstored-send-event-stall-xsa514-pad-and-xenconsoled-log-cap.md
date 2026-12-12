# C `xenstored` watch-event stall, XSA-514 live-update `pad` follow-up, and unbounded `xenconsoled` guest logs

Any qube can freeze xenstore for every other qube for about 30 seconds per transaction, and any qube can fill dom0's root file system with console output in about half an hour. Both are availability problems only: no data is read or changed in another domain.

Qubes treats denial of service as outside its security bulletin bar, so this report sits in folder `02`. The Qubes maintainer declined both Qubes pull requests for these fixes; see [Upstream response](#upstream-response). A third bug, in the live-update stream of upstream Xen 4.22 and `staging`, does not affect Qubes 4.3 (Xen 4.19).

| | |
|---|---|
| **Classification** | Folder `02`, availability only. MEDIUM for the `xenstored` stall and the `xenconsoled` disk fill. |
| **Affected versions** | C `xenstored` and `xenconsoled` in Qubes `xen` `4.19.6-7` and `xen.git` `staging` `f0afc445e945`. The `pad` bug: Xen 4.22.0 and later, `staging`. |
| **How it was proven** | Unit harness that links the real `tools/xenstored/*.c` objects with mocked Xen libraries, timed at `-O2` and under ASan/UBSan. `xenconsoled`: real `main.c` and `io.c` built with `-Wall -Wextra -Werror -fsanitize=address,undefined`, plus a read-only check of the Qubes 4.3.2 dom0 unit and `logrotate` files. Nothing was run against a live dom0 `xenstored` or `xenconsoled`. |
| **Upstream** | Qubes PRs [`qubes-vmm-xen#229`](https://github.com/QubesOS/qubes-vmm-xen/pull/229) (`xenstored`) and [`#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230) (`xenconsoled` cap) were both closed by marmarek on 11 December 2026; see [Upstream response](#upstream-response). RFC patches posted to xen-devel on 11 December 2026: watch-event stall [`<179702201014.2145917.10148309666026579964@proton.me>`](https://lore.kernel.org/all/179702201014.2145917.10148309666026579964@proton.me/), XSA-514 `pad` [`<179702205200.2146249.12105238401246341791@proton.me>`](https://lore.kernel.org/all/179702205200.2146249.12105238401246341791@proton.me/), transaction accounting [`<179702199546.2145845.9867698282935870140@proton.me>`](https://lore.kernel.org/all/179702199546.2145845.9867698282935870140@proton.me/), stale permissions [`<179702202398.2145993.3535202037793104587@proton.me>`](https://lore.kernel.org/all/179702202398.2145993.3535202037793104587@proton.me/), `DOMID_ANY` [`<179702203767.2146074.10639093054612052308@proton.me>`](https://lore.kernel.org/all/179702203767.2146074.10639093054612052308@proton.me/), `xenconsoled` log cap [`<179702206591.2146451.14048442832911466255@proton.me>`](https://lore.kernel.org/all/179702206591.2146451.14048442832911466255@proton.me/). No replies yet. |
| **Verified fix** | `xenstored`: [`03`](../../patches/verified/ecosystem-xenstored-20261211/03-xen-staging-xenstored-0001-connection-reset-target-release.patch) to [`08`](../../patches/verified/ecosystem-xenstored-20261211/08-xen-staging-xenstored-0006-xs-state-watch-ext-pad-v2.patch) (RFC series for `staging`) and [`09`](../../patches/verified/ecosystem-xenstored-20261211/09-qubes-vmm-xen-4.19.6-7-xenstored-watch-event-and-ta-accounting-v2.diff) (the guest-reachable part for Qubes 4.19.6-7). `xenconsoled`: [`10`](../../patches/verified/ecosystem-xenstored-20261211/10-qubes-vmm-xen-4.19.6-7-xenconsoled-log-cap-v2.diff) and [`11`](../../patches/verified/ecosystem-xenstored-20261211/11-xen-staging-xenconsoled-log-cap-v2.diff). |

## 1. `send_event()` stall in C `xenstored`

Watch events aren't counted as outstanding requests and are charged only `len + 16` bytes of the guest's memory quota. Before checking the quota, `send_event()` scans the whole pending-event list with `memcmp()` to drop duplicates. A guest that sets many watches on its own nodes and commits one transaction that touches many nodes makes `xenstored` do a quadratic scan.

| Build | One `XS_TRANSACTION_END` (600 nodes x 127 watches) |
|---|---|
| Qubes 4.19.6-7, unpatched, `-O2` | 30,185 ms |
| `staging`, unpatched, `-O2` | 28,604 ms |
| Unpatched, hash-colliding names and tokens, `-O2` | 26,322 ms |
| v2 patch, `-O2` | 65 ms (84 ms with colliding names) |

While `xenstored` is busy, every domain's xenstore traffic stops. That includes qube start, device attach, and vchan setup, so new qrexec connections wait too. How often a guest can repeat the stall under the write-rate limiter was not measured.

The fix charges each queued event about 370 bytes, so the existing 2.5 MiB quota caps a guest at about 6,900 pending events. An earlier version also added a hash table for the duplicate check. Review rejected it: the hash is DJB2, and equal-length collisions such as `"aZ"`/`"b9"` let a guest force one long chain (250 ms against 84 ms for the plain scan). v2 keeps the linear scan and relies on the cap.

Trade-off: a guest whose own nodes already use most of its memory quota now has watch events dropped sooner. dom0 and other privileged connections have no quota, so `libxl` and `qubesd` bursts are unaffected.

## 2. XSA-514 follow-up: missing `pad` in `struct xs_state_watch_ext` (upstream only)

The struct is `uint32_t`, three `uint16_t`, then `uint8_t data[]`. So `sizeof` is 12 but `offsetof(data)` is 10. The writer puts the path at offset 12 after two uninitialized stack bytes, and the reader takes it from offset 10. On the next live update `xenstored` either aborts or restores watches with the wrong path and token. Any guest can register depth watches, because `XENSTORE_SERVER_FEATURE_WATCHDEPTH` is in the default features. The administrator's next live update then trips it. The harness shows `FATAL: allocation error for read watch` on unpatched `staging`.

Watch depth shipped in Xen 4.22.0. Qubes 4.3 uses Xen 4.19 and is not affected. Qubes also does not support xenstore live update at all (marmarek on `qubes-vmm-xen#229`), so this part has no Qubes impact. The fix adds the `pad` field the migration spec already documents (`docs/designs/xenstore-migration.md`) and still reads streams written by an unfixed 4.22 `xenstored`.

## 3. Unbounded guest console logs in `xenconsoled`

Qubes 4.3.2 dom0 runs `xenconsoled --log=all --timestamp=all` on the 20 GiB root file system. `logrotate` runs daily with weekly rotation and no `size` or `maxsize` for `/etc/logrotate.d/xen`. `xenconsoled` reads up to 150 console batches per second per guest, and with timestamps each newline becomes 23 bytes on disk. A guest that writes only newlines produces about 6.74 MiB/s, so 12 GiB of free space is gone in about 30 minutes.

The fix caps each log file at 64 MiB by default (`-m`/`--log-max-size=BYTES`, `0` disables). It checks the size with `fstat()` on the open file, so both `logrotate copytruncate` and a `SIGHUP` reopen resume logging. Output to `xl console` is not affected. The first version accepted `--log-max-size=-1` (it wrapped to 18 EiB) and made 4,096 `fstat()` calls per 2 KiB batch once capped. v2 rejects negative values and makes one call per batch.

Trade-off: once a file reaches the cap, new console output for that qube is not logged until the file is rotated. The Qubes maintainer declined this cap for Qubes because it may lose important logs (`qubes-vmm-xen#230`).

## Am I affected?

In dom0:

```sh
rpm -q xen-runtime                                     # 4.19.6-7 and earlier have both bugs
systemctl cat xenconsoled | grep -o -- '--log=[a-z]*'  # --log=all means guest output is logged
grep -E 'size|maxsize' /etc/logrotate.d/xen            # no output means no size limit
du -sh /var/log/xen/console; df -h /
```

## Workaround

There is no workaround for the `xenstored` stall short of shutting down the qube that causes it.

For the console logs, an override that logs only the hypervisor stops the disk fill. **Caveat:** `--log=hv` stops logging guest console output completely, That loses more than the size cap, which the Qubes maintainer declined because it may lose important logs. Use it only if you accept losing those logs. This was not tested in the lab; check that the `ExecStart` line matches yours first.

```sh
sudo systemctl edit xenconsoled
# [Service]
# ExecStart=
# ExecStart=/usr/sbin/xenconsoled -i --log=hv --log-dir=/var/log/xen/console --replace-escape --timestamp=all
sudo systemctl restart xenconsoled
```

Adding `maxsize` to `/etc/logrotate.d/xen` only helps when `logrotate` runs, which is once a day by default, so it doesn't stop a fast flood.

## Verify after patching

`xenconsoled --help` lists `-m, --log-max-size=BYTES`, and `xenconsoled --log-max-size=-1` exits with an error instead of starting. For `xenstored` there is no simple user-side check; the harness numbers above are the evidence.

## Upstream response

marmarek closed [`qubes-vmm-xen#230`](https://github.com/QubesOS/qubes-vmm-xen/pull/230) (`xenconsoled` log cap) on 11 December 2026: "This is not wanted, may cause loosing important logs. And also, please do not open minor pull request, as you are basically doing denial of service on our review." We acknowledged that and apologised on the PR.

He closed [`qubes-vmm-xen#229`](https://github.com/QubesOS/qubes-vmm-xen/pull/229) (`xenstored` stall and XSA-514 `pad`) the same day: "We don't support xenstore live update, and relevant XSA (and other) patches are pulled via point releases (on devel version, which doesn't have full security support)."

So neither fix will be carried in Qubes. Any fix would come from upstream Xen through a point release. The RFC patches on xen-devel are listed in the table at the top.

## Review verdicts and refuted claims

| Claim | Verdict |
|---|---|
| `send_event()` CPU stall | Confirmed, MEDIUM (availability). Earlier 47 to 82 s figures were ASan timings. |
| Heap growth from queued watch events (20 to 26 MiB) | Downgraded. Bounded per guest by existing quotas and freed when events drain. Not a dom0 out-of-memory path. |
| Unaccounted reads of missing nodes inside transactions | Downgraded to a quota-accounting gap (about 20 to 22 MiB per guest ceiling). Fixed in `04`. |
| `ignore_connection()` leaves delayed requests | Downgraded. Needs an admin-started live update. Fixed in `03`. |
| Recycled domid inherits node permissions at transaction commit | Downgraded. Qubes allocates domids sequentially and never reuses them within a boot. Upstream needs a 32k-domain wraparound with a transaction held open. Fixed in `06`. |
| `DOMID_ANY` NULL dereference | Downgraded. Only dom0 root can reach it through the `0600` socket. Fixed in `07`. |
| XSA-514 `pad` | Confirmed, MEDIUM, upstream 4.22 and `staging` only |
| `oxenstored` history pinned by an open transaction | **Refuted under the default configuration.** Upstream commit `864a269682` (2017) already trims history every 50 ms (`conflict-max-history-seconds`). The earlier test had stubbed that trim out. Qubes 4.3.2 runs C `xenstored` anyway. |
| `xenconsoled` disk fill | Confirmed, MEDIUM (availability) |

## Patch notes

The six `staging` patches are an RFC series. They carry no `Signed-off-by:` line, because they come from an anonymous contributor. A note under `---` in each asks a maintainer to take them over under their own name. `03` bundled several small fixes. It was split on 12 December 2026: its two guest-reachable use-after-free fixes went to xen-devel as a separate RFC ([`<179706346248.2832069.3370258683460011985@proton.me>`](https://lore.kernel.org/all/179706346248.2832069.3370258683460011985@proton.me/)), and the rest was dropped ([why](../../verification/xen-recheck-2026-12-12/xenstored-bundle-03-parts-not-sent.md)). The mailed `04` to `08` and the `xenconsoled` patch each apply to `staging` `fd1959f8f6f5` on their own; none depends on `03`. `03` to `08` apply with `git am` on `staging` `f0afc445e945`. With Xen's own warning flags the patched tree builds cleanly, with and without `-DNO_LIVE_UPDATE`. The full harness under ASan reports nothing.

Not tested: a live dom0 `xenstored` or `xenconsoled`, a real live update, and the stable-4.22 backport status of XSA-514.
