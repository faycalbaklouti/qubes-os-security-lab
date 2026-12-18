# qubes-core-admin-linux#253: dom0 keeps the Linux default limit of 1024 grant pages (withdrawn)

Allocating 2,048 grant pages in dom0 failed at the Linux default limit of 1024. The pull request raised the limit to 65536 pages. With its package the same allocation succeeded, and a custom limit set by the administrator was kept. The run was on a live Qubes OS 4.3.2 dom0 on 12 December 2026, and its log is [`e2e-live-dom0.log`](e2e-live-dom0.log).

The pull request is [QubesOS/qubes-core-admin-linux#253](https://github.com/QubesOS/qubes-core-admin-linux/pull/253), related to [QubesOS/qubes-issues#11373](https://github.com/QubesOS/qubes-issues/issues/11373). Its reason for the change was that stalled calls from dom0 to the clock qube can fill this pool, and then new qubes fail to start. The run below tested the limit, not that scenario. This record tested its head `6b501059a2687d66108091469b658ff1cdeec568` on the base `f2120f69f8fa906698d994c68880c48a2ee87ddd`.

On 16 December 2026 the audit [closed the pull request without merging it](https://github.com/QubesOS/qubes-core-admin-linux/pull/253#issuecomment-7767331136). A higher limit would only delay filling the pool while unanswered clock requests pile up. [QubesOS/qubes-core-admin#1016](https://github.com/QubesOS/qubes-core-admin/pull/1016) proposes a lock and a timeout instead, because dom0 waits indefinitely for the clock qube to reply.

## Result

Both packages were built as RPMs and installed in the dom0.

| Check | Stock | PR #253 |
|---|---|---|
| limit after the RPM install | 1024 | 65536 |
| allocate 2,048 grant pages in dom0 | fails | succeeds |
| `udevadm trigger` from a limit of 1024 | no rule installed | raised to 65536 |
| regression: custom limit of 131072 | not run | kept |

The limit is `/sys/module/xen_gntalloc/parameters/limit`. With the PR, `%post` raises it right after the install. The allocation is an `IOCTL_GNTALLOC_ALLOC_GREF` call, and on stock it fails with `ENOSPC`. The udev command is `udevadm trigger --settle --action=add /sys/module/xen_gntalloc`, and the new rule `50-qubes-xen-gntalloc.rules` raises a limit of 1024 on that event. On stock the rule file doesn't exist, so nothing raises the limit there. The custom limit was set in `/etc/modprobe.d`. It was still 131072 after the udev trigger and the RPM reinstall, and `modprobe -c` lists it last, so it wins.

Stock, lines 19 to 23 of [`trace-before-stock.log`](trace-before-stock.log):

```text
qubes-core-dom0-linux-4.4.1-1.stock.a2ff2c3b2864.fc41.x86_64
limit=1024
ls: cannot access '/usr/lib/modprobe.d/00-qubes-xen-gntalloc.conf': No such file or directory
ls: cannot access '/usr/lib/udev/rules.d/50-qubes-xen-gntalloc.rules': No such file or directory
Allocating 2048 grant pages via /dev/xen/gntalloc (rc=1): IOCTL_GNTALLOC_ALLOC_GREF: No space left on device
```

<details><summary>With the PR: the limit is 65536 after the install, the allocation succeeds, and both regression checks pass</summary>

Lines 19 to 34 of [`trace-after-pr253.log`](trace-after-pr253.log):

```text
qubes-core-dom0-linux-4.4.1-1.pr253.6b501059a268.fc41.x86_64
limit immediately after RPM %post: 65536
-rw-r--r-- 1 root root 253 Dec 12 09:22 /usr/lib/modprobe.d/00-qubes-xen-gntalloc.conf
-rw-r--r-- 1 root root 300 Dec 12 09:22 /usr/lib/udev/rules.d/50-qubes-xen-gntalloc.rules
options xen_gntalloc limit=65536
Allocating 2048 grant pages via /dev/xen/gntalloc (rc=0): READY base_gref=2100 count=2048 contig=0

--- 3. REGRESSION A: udev rule 50-qubes-xen-gntalloc.rules raises default 1024 -> 65536 on module add ---
Before udevadm trigger: limit=1024
After udevadm trigger --settle (from 1024): limit=65536

--- 4. REGRESSION B: Custom administrator override (limit=131072) is preserved by udev rule, %post, and modprobe.d sort order ---
After udevadm trigger + RPM reinstall with custom 131072: limit=131072
modprobe -c order (last line wins in kmod):
options xen_gntalloc limit=65536
options xen_gntalloc limit=131072
```

</details>

## Environment

A live Qubes OS 4.3.2 dom0, running as a KVM guest, with Xen 4.19.6 and dom0 kernel 6.18.64-1.qubes.fc41.x86_64. KSM was enabled on the outer host. The test measured neither timing nor memory use.

The two RPMs are `qubes-core-dom0-linux-4.4.1-1.stock.a2ff2c3b2864.fc41.x86_64.rpm` and `qubes-core-dom0-linux-4.4.1-1.pr253.6b501059a268.fc41.x86_64.rpm`. The name of the stock package carries the commit `a2ff2c3b2864`, while the log names `f2120f69` as the stock base. `f2120f69` is the next commit after `a2ff2c3b2864` and changes only `dom0-updates/qubes-dom0-update`, and neither tree has anything about `xen_gntalloc`, so the stock result is the same for both. Both were installed for the test, and the earlier state was restored after it.

## Not covered

No initramfs was rebuilt and dom0 wasn't rebooted, so `xen_gntalloc` was never loaded again from an initramfs. The module is already loaded in a running Qubes 4.3.2 dom0, and the two paths that matter were checked live: the udev rule on a module `add` event, and the merge order that `modprobe -c` prints.

## Files

| File | What it holds |
|---|---|
| [e2e-live-dom0.log](e2e-live-dom0.log) | the whole run: stock, the PR and both regression checks |
| [trace-before-stock.log](trace-before-stock.log) | the stock part |
| [trace-after-pr253.log](trace-after-pr253.log) | the part with the PR, and the regression checks |
| [traces.md](traces.md), [tested-paragraph.md](tested-paragraph.md) | both traces as folds, and the test summary written for the PR description |

<!-- models: QubesOS/qubes-core-admin-linux#253 -->
## Models used for each step of QubesOS/qubes-core-admin-linux#253

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution record) |
| verification | Claude Opus 5.5 (12 Dec, lane L8-e2e-build-boot; attribution record) |
| code | Gemini 4 Carbon wrote 66 of the 103 distinct added lines of 6b501059 (attribution record); not kept, nothing is pushed |
| review | Claude Fable 5.2 and Gemini 4 Carbon (11 Dec; attribution record), GPT 6.3 Astra and Gemini 4 Neon (council RCALW2-253, 15 Dec: both chose withdrawal), GPT 6.3 Astra (this lane: plan round 1, chose withdrawal; reply round 2, cut and reader test, clean; council RESUBMIT-V3-core-admin-linux-2-PR-253) |
| text | closing comment by Claude Fable 5.1 (prose_writer.py --kind reply in a clean context; /srv/prose-writer/RESUBMIT-V3-core-admin-linux-2-PR-253/MODEL.txt), cuts by GPT 6.3 Astra, disclosure by Claude Opus 5.5 |
| kind judgement | [bug:mid] stays on the title; availability only, no security claim (Claude Opus 5.5, this lane; GPT 6.3 Astra agreed in plan round 1) |
| decision | Claude Opus 5.5 (lane RESUBMIT-CODE-core-admin-linux-w2 on 15 Dec, confirmed in this lane on 16 Dec) |
<!-- /models: QubesOS/qubes-core-admin-linux#253 -->

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.
