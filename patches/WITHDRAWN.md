# Withdrawn and repaired patches

Eighteen third-pass and fourth-pass patch bundles were withdrawn on 2 December 2026 because review found them unsafe, incomplete or unverified. Never apply them. Their old public links now hold a warning instead of a diff, and their original bytes are kept in `withdrawn/` folders for investigation only.

On 5 December 2026 all eighteen were superseded by single-concern replacement patches in [`patches/verified/`](verified/README.md), compiled with `-Werror` and tested with sanitizers. That folder has 405 verified patch files in all: 82 replacements, 20 frontier, 133 full-saturation, 94 [post-saturation and unified Pass-2](verified/post-saturation/README.md) and 76 [expansion and community](verified/expansion/README.md) patches. Live and nested-Xen runs after the fixes are in [Traces 26 to 56](../traces/README.md). The tables record the reasons as of 2 December 2026. Later updates are dated.

## The eighteen withdrawn bundles

| Withdrawn patch | Why it is unsafe, and what it needs |
|---|---|
| [fourth-pass/16 netback](fourth-pass/16-linux-xen-netback-mcast-xdp-hash-fixes.patch) ([unsafe original](fourth-pass/withdrawn/16-UNSAFE-linux-xen-netback-mcast-xdp-hash-fixes.patch)) | Deleting the whole `drivers/net/xen-netback/common.h` (442 lines) would break compilation. `xenvif_mcast_match()` would deadlock because it never releases the added spinlock. Clamping `xdp-headroom >= 4096` to `0x7fff` leaves the reported invalid value. The live panic of the multicast race (#11328) before the fix is genuine, but this patch has no completed run after the fix. Never apply or build it: the multicast race, the `xdp-headroom` loop and the reconnect without `ctrl-ring-ref` need separate, tested fixes. On 3 December 2026 a replacement patch for the multicast race passed 10,000 rounds in [Trace 27](../traces/27-live-netback-m4-01-post-fix-10000-rounds.txt), and on 11 December Qubes shipped the upstream fix in [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt). |
| [third-pass/05 NetVM and firewall bundle](third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch) ([unsafe original](third-pass/withdrawn/05-UNSAFE-qubes-core-agent-linux-firewall-and-nftables.patch)) | It replaces the permissive upstream forward policy with a broad `policy drop`, which may break containers and hotspots that are meant to work (`group 0`). It narrows the virtual DNS DROP rules for the case without a resolver to `iifgroup 2`, which may expose raw virtual DNS forwarding from group 0. The old tests didn't cover those paths, and live Trace 13 used a manual rule, not this patch. Split it into #11320 and #11321 before approval. On 18 December 2026 those two fixes are open as [qubes-core-agent-linux#705](https://github.com/QubesOS/qubes-core-agent-linux/pull/705) and [#704](https://github.com/QubesOS/qubes-core-agent-linux/pull/704). |
| [third-pass/03 core admin](third-pass/03-qubes-core-admin-firewall-restore-devices.patch) ([unsafe original](third-pass/withdrawn/03-UNSAFE-qubes-core-admin-firewall-restore-devices.patch)) | It bundles a change to device behavior that Qubes intends, as the answer on [#11323](https://github.com/QubesOS/qubes-issues/issues/11323) explained. Its global IP setter can stop `qubesd` from starting when an existing `qubes.xml` has duplicate manually set IPs. Its timer for expiring rules doesn't run after a restart when `vm.firewall` is loaded lazily, and it skips rules that have already expired. Several hunks don't apply to `release4.3`. Never apply it as a bundle: #11317, #11318 and #11319 each need a separate patch that is safe and works on the release branch. On 18 December 2026 the fixes for #11318 and #11319 are open as [qubes-core-admin#1000](https://github.com/QubesOS/qubes-core-admin/pull/1000) and [#999](https://github.com/QubesOS/qubes-core-admin/pull/999). |
| [fourth-pass/10 xenstored](fourth-pass/10-xen-419-xenstored-domain-uaf-and-libxenvchan-init.patch) ([unsafe original](fourth-pass/withdrawn/10-UNSAFE-xen-419-xenstored-domain-uaf-and-libxenvchan-init.patch)) | Unlinking a connection can free its child `domain`, and `domain->conn = NULL` then writes through the freed object in `xenstored`, which runs as root. The post-fix model of Trace 22 didn't compile this diff. There is no safe combined fix for XenStore and vchan. |
| [fourth-pass/17 PCI and SCSI backends](fourth-pass/17-linux-xen-pciback-and-scsiback-fixes.patch) ([unsafe original](fourth-pass/withdrawn/17-UNSAFE-linux-xen-pciback-and-scsiback-fixes.patch)) | `pending_req->if (!nr_segments)` is invalid C. The existing IRQ unbind before the flush stays, and a second unbind of IRQ `-1` may follow it. There is no working kernel fix. |
| [fourth-pass/22 `/dev/xen/*` bundle](fourth-pass/22-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.patch) ([unsafe original](fourth-pass/withdrawn/22-UNSAFE-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.patch)) | Its eight changes were never built. They include a synchronous unmap that may wait while the caller holds a GUP pin (a deadlock), a reference lifetime that conflicts with the blkback patch, and a code path that Qubes disables. Split it by driver, and test each part. |
| [fourth-pass/24 GUI agent](fourth-pass/24-qubes-gui-agent-linux-clipboard-and-window-flags.patch) ([incomplete original](fourth-pass/withdrawn/24-INCOMPLETE-qubes-gui-agent-linux-clipboard-and-window-flags.patch)) | It enlarges a 12-element buffer to 16, but a property that claims 40 items can still overflow it. It doesn't check the property type, format or item count. It is withdrawn as a complete security fix. |
| [fourth-pass/25 qrexec policy](fourth-pass/25-qubes-core-qrexec-daemon-oob-and-null-deref.patch) ([unsafe original](fourth-pass/withdrawn/25-UNSAFE-qubes-core-qrexec-daemon-oob-and-null-deref.patch)) | `strncmp(buf, buf, len)` always matches. A policy child killed by a signal can be marked ALLOW. `buf` is undeclared in `reap_children()`, and the claimed NULL fix is absent. This is a fail-open authorization risk: never install it. On 18 December 2026 the open fix for killed policy handlers is [qubes-core-qrexec#256](https://github.com/QubesOS/qubes-core-qrexec/pull/256). |
| [third-pass/04 restore and template](third-pass/04-qubes-core-admin-client-paranoid-restore-and-qvm-template.patch) ([unsafe original](third-pass/withdrawn/04-UNSAFE-qubes-core-admin-client-paranoid-restore-and-qvm-template.patch)) | Its cleanup of restore tags is unsafe when a restore fails partway or on the next restore, and it silently removes legitimate configuration. Its unrelated `qvm-template` hardening needs a separate review. The newer isolated v2 cleanup draft also failed hostile review: it reports success when the cleanup fails, and one guest auto-cleanup path skips the finalization. Neither version is a fix, and the duplicate IP stays unfixed. On 18 December 2026 later fixes for the same problems are open: [qubes-core-admin-client#543](https://github.com/QubesOS/qubes-core-admin-client/pull/543) drops restore-only tags from restored qubes, and [qubes-core-admin#1011](https://github.com/QubesOS/qubes-core-admin/pull/1011) refuses to start a qube whose IP is already in use on its net qube. |
| [third-pass/08 appicons](third-pass/08-qubes-desktop-linux-common-appicons-traversal.patch) ([incomplete original](third-pass/withdrawn/08-INCOMPLETE-qubes-desktop-linux-common-appicons-traversal.patch)) | Its strict regex for desktop names rejects valid names, `_private.desktop` among them. The diff doesn't apply on the maintained `release4.3` branch or on PR #81. A separate [review-only replacement with unit tests](../verification/maintainer-triage/candidates/11324/README.md) doesn't prove a live chain through feature setting and backup restore. On 18 December 2026 a hardening fix is open as [qubes-desktop-linux-common#84](https://github.com/QubesOS/qubes-desktop-linux-common/pull/84). |

Eight more were withdrawn after review of Trace 20 and the QEMU patches.

| Former link (not a patch) | Why it was withdrawn |
|---|---|
| [fourth-pass/11](fourth-pass/11-qemu-xen-hvm-dirty-bitmap-bounds.patch) ([incomplete original](fourth-pass/withdrawn/11-INCOMPLETE-qemu-xen-hvm-dirty-bitmap-bounds.patch)) | The dirty-bitmap diff lacks the range containment check and the dirty offset for split ranges. There is no QEMU 9.0.2 package and no test on the real code before and after. |
| [fourth-pass/12](fourth-pass/12-qemu-xen-mapcache-vaddr-and-chain-invalidation.patch) ([unsafe original](fourth-pass/withdrawn/12-UNSAFE-qemu-xen-mapcache-vaddr-and-chain-invalidation.patch)) | Three of its four hunks fail on Qubes QEMU 9.0.2. The diff for a newer tree unmaps grant-backed entries incorrectly and leaves the replacement lookup ambiguous. |
| [fourth-pass/13](fourth-pass/13-qemu-lsi53c895a-unplug-uaf-and-msgout.patch) ([unsafe original](fourth-pass/withdrawn/13-UNSAFE-qemu-lsi53c895a-unplug-uaf-and-msgout.patch)) | The bundled QEMU LSI diff fails on QEMU 9.0.2, where an `object_unref` can lack its paired `object_ref`. Default Linux HVMs unplug this device. |
| [fourth-pass/15](fourth-pass/15-qubes-stubdom-double-buffer-fix.patch) ([unverified original](fourth-pass/withdrawn/15-UNVERIFIED-qubes-stubdom-double-buffer-fix.patch)) | The published QSTUB-05 test failed to link. A separate UBSan check after the patch found `memcpy` called with NULL and a length of zero. |
| [fourth-pass/18](fourth-pass/18-linux-usbip-core-iso-and-actual-length.patch) ([unverified original](fourth-pass/withdrawn/18-UNVERIFIED-linux-usbip-core-iso-and-actual-length.patch)) | A limited build of the kernel object is not a test of the real driver before and after. The advisory wrongly credits this patch with a separate hunk that resets errors. |
| [fourth-pass/19](fourth-pass/19-linux-usbip-vhci-tx-rx-dequeue-uaf.patch) ([unsafe original](fourth-pass/withdrawn/19-UNSAFE-linux-usbip-vhci-tx-rx-dequeue-uaf.patch)) | The VHCI dequeue uses the port of the immediate USB child instead of the root hub port, so it picks the wrong vdev behind an external hub. |
| [fourth-pass/20](fourth-pass/20-linux-xen-netfront-rx-double-fetch-and-xdp.patch) ([unsafe original](fourth-pass/withdrawn/20-UNSAFE-linux-xen-netfront-rx-double-fetch-and-xdp.patch)) | It has an XDP tailroom regression and doesn't handle multislot final fragments. The published pre-fix model ran the fixed code. |
| [fourth-pass/21](fourth-pass/21-linux-xen-blkfront-free-ring-uaf-double-free.patch) ([incomplete original](fourth-pass/withdrawn/21-INCOMPLETE-linux-xen-blkfront-free-ring-uaf-double-free.patch)) | Split block requests may leak grant and bounce-page references. The published pre-fix model ran the fixed code. |

### Checking the archived originals

The archived originals keep their diff indentation and trailing spaces byte for byte. So a full-tree `git diff --cached --check` reports whitespace in these archives, while the diff outside them passes a scoped whitespace check. CI checks the SHA-256 of each archive, and the archives are not reformatted just to silence a warning. To verify them, run in `patches/`:

```console
$ sha256sum -c <<'EOF'
0bd498996605dcf22b55b26c764dee4d2c58161eb91c901e6ce24fdf39e3540a  fourth-pass/withdrawn/16-UNSAFE-linux-xen-netback-mcast-xdp-hash-fixes.patch
d089fc84907a597a4e0cdf2de4df035e6951240587abf2f3bfe13fe3e54040c5  third-pass/withdrawn/05-UNSAFE-qubes-core-agent-linux-firewall-and-nftables.patch
ef42757a5a1f8608d01f7d4abf00c7971da37b54527c97bc5bce79caf4f50718  third-pass/withdrawn/03-UNSAFE-qubes-core-admin-firewall-restore-devices.patch
cd92dadc2da2436aac58a4739ed0a0e52c371d04b8b9988d96e3a7bda533b352  fourth-pass/withdrawn/10-UNSAFE-xen-419-xenstored-domain-uaf-and-libxenvchan-init.patch
7c5c598cd95d3d9ebeb2342ee7673e3115875c2252467f49fd75044ff31974c2  fourth-pass/withdrawn/17-UNSAFE-linux-xen-pciback-and-scsiback-fixes.patch
7276b6c0bdc75e72c6c676420739a0689b4b73c05b733a7d3ceb87eb67df63ee  fourth-pass/withdrawn/22-UNSAFE-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.patch
b5f3e9567722187a4702fcebcf66736683d58b4605dfcfc627b2ea062fb39bc7  fourth-pass/withdrawn/24-INCOMPLETE-qubes-gui-agent-linux-clipboard-and-window-flags.patch
637e25b959b9bc035ad8524df506ae0994e81cf960c5151e9a5512942339a03b  fourth-pass/withdrawn/25-UNSAFE-qubes-core-qrexec-daemon-oob-and-null-deref.patch
9584977242b681d405c6c5c913b1196a143c22ce645eb44b923fe102d19b13e5  third-pass/withdrawn/04-UNSAFE-qubes-core-admin-client-paranoid-restore-and-qvm-template.patch
90e0332f93fbf4a76371d84f100cce9b32f76fdc706326f0548b587aceaf59e0  third-pass/withdrawn/08-INCOMPLETE-qubes-desktop-linux-common-appicons-traversal.patch
2e2cd923f83234964757e3d6b1a3cc837470319a10711c0dffaa016bdc1953e0  fourth-pass/withdrawn/11-INCOMPLETE-qemu-xen-hvm-dirty-bitmap-bounds.patch
0a7927937fabcc09ecf4307a6a148e9ddbe603bcf94db44f9f0547825725c392  fourth-pass/withdrawn/12-UNSAFE-qemu-xen-mapcache-vaddr-and-chain-invalidation.patch
ca8938b5042bc9a9f28dcd1815928d4830439b66c7e9a3e5c4b965d7725adc83  fourth-pass/withdrawn/13-UNSAFE-qemu-lsi53c895a-unplug-uaf-and-msgout.patch
6a1ca1751df72c680f01df334659c371f50eec92eca9d1e0bce4278e3be34342  fourth-pass/withdrawn/15-UNVERIFIED-qubes-stubdom-double-buffer-fix.patch
1214ea32cc27efb6530e22cd0f184b2f519d8ff3a26996436314be0b0b2f7363  fourth-pass/withdrawn/18-UNVERIFIED-linux-usbip-core-iso-and-actual-length.patch
362bcca28a134599ad20c574ae1a4e785b4507c6c8b371661bf1616e2b2e4b94  fourth-pass/withdrawn/19-UNSAFE-linux-usbip-vhci-tx-rx-dequeue-uaf.patch
8697c06f6c61f29370970137cce48334735f3506ab9c7261821b00793850bd9d  fourth-pass/withdrawn/20-UNSAFE-linux-xen-netfront-rx-double-fetch-and-xdp.patch
9b39b34177f40f2f17fb6e2695c12ec21cf7368039af08680adf41b98f2c642b  fourth-pass/withdrawn/21-INCOMPLETE-linux-xen-blkfront-free-ring-uaf-double-free.patch
EOF
```

### Logs that no longer count as evidence

The old [fourth-pass dry-run log](fourth-pass/verification.log), the [third-pass log of runs before and after](third-pass/verification.log), and the logs of the [26-diff](../verification/maintainer-triage/series-check-2026-12-02.txt) and [25-diff](../verification/maintainer-triage/series-check-after-withdrawal-2026-12-02.txt) series checks are invalid as evidence of a fix. An unsafe patch can apply and pass a narrow mock test. A withdrawal is not a new verified fix.

### Removed in the second review pass

The second review pass (30 November 2026) removed nine patch files from `patches/`. Reviewers found new bugs in seven. An upstream fix superseded one that day, and one addressed a retracted claim. Their earlier versions stay in the git history: `git log -- patches/<name>.patch`.

## Repaired and back in `patches/`

Each repaired patch drops the parts the reviewers found wrong and has one change per commit. Every kept change has a test that fails before it and passes after it, and the maintainer ran those tests again separately ([maintainer re-runs](../verification/adversarial-review/second-pass/patch-evidence/maintainer-reverify-r4/README.md)).

Editions of the second-pass series for `origin/HEAD` (`main` and `release4.3`) that don't overlap and apply without conflicts next to [`verified/`](verified/README.md) are in [`verified/post-saturation/pass2-unified/`](verified/post-saturation/pass2-unified/README.md). Unified rebases of `split-gpg`, `split-gpg2` and `usb-proxy` are in [`verified/saturation/s6-ipc-unpacker-usb-auth/`](verified/saturation/s6-ipc-unpacker-usb-auth/). On 5 December 2026, `qubes-gui-daemon` `v4.3.20` in R4.3 `current-testing` and `security-testing` also brought the upstream fixes for #11316 and for the clipboard.

### [`qubes-core-agent-linux.patch`](qubes-core-agent-linux.patch) and [`qubes-core-agent-linux-firewall-leaks.patch`](qubes-core-agent-linux-firewall-leaks.patch)

In the first version, a change to `network/qubes-nmhook` rewrote the DNS redirect when a tunnel went down, which could send DNS to the ISP's resolver. Another change cut forwarding whenever a user firewall script exited with an error, which broke existing scripts. The full patch also carried a change for a retracted claim (`qvm-connect-tcp`).

Those three changes are removed. The firewall-only patch has 2 commits: keep forwarding filtered while `qubes-firewall` is stopped, and load the IPv6-disabled rules when IPv6 is off. It passes the whole upstream `qubesagent/test_firewall.py`, `test_006_init` included. The IPv6 change is now open upstream as [qubes-core-agent-linux#710](https://github.com/QubesOS/qubes-core-agent-linux/pull/710). A related later change, which keeps forwarding off while `qubes-firewall` fails to start, was tested live and kept in this tracker ([proof](../proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/README.md)).

### [`qubes-gui-daemon.patch`](qubes-gui-daemon.patch)

The first clipboard time check used a 32-bit comparison. After about 24.9 days without clipboard use, all copies and pastes failed. The patch also bundled unrelated changes.

The time check now works for any gap. Tests covered a 46.6-day gap and X time wraparound. The patch is split into 15 commits, and a 2-commit backport for the 4.3 line is in [`backports/`](backports/README.md). Three of its fixes were later sent as separate pull requests, all still open:

- [qubes-gui-daemon#190](https://github.com/QubesOS/qubes-gui-daemon/pull/190): a larger send buffer for clipboard images
- [qubes-gui-daemon#191](https://github.com/QubesOS/qubes-gui-daemon/pull/191): the allocation for cardinal properties
- [qubes-gui-daemon#200](https://github.com/QubesOS/qubes-gui-daemon/pull/200): cork commands that arrive without a stream in `pacat-simple-vchan`

### [`qubes-linux-kernel.patch`](qubes-linux-kernel.patch)

The netback control-ring fix of the first version turned the carrier off without disabling the interface, so the interrupt thread could loop forever (the old test hid this with a stub). The privcmd change didn't fix the use-after-free it named. An embedded patch header named the Qubes security team as its author.

The netback fix now disables the interface, and its test runs the real loop. The privcmd change is dropped, because Qubes kernels don't build that code: `CONFIG_XEN_PRIVCMD_EVENTFD` needs `CONFIG_XEN_VIRTIO`, which `config-qubes` turns off. The authorship is corrected. The patch is rebased on QubesOS upstream `3510738` (kernel 7.3.6). On the signature-verified 7.3.6 source, 11 of its tests fail on upstream, and 30 pass on the branch.

### [`qubes-vmm-xen-r4.3.patch`](qubes-vmm-xen-r4.3.patch)

In the first version, two of the four commits didn't apply on their own. The console filter for control characters could be bypassed across reads. The patch changed defaults without saying so: eager FPU switching on every CPU, a CPU feature exposed to guests, and extra CPU model lists. An embedded patch header named the Qubes security team as its author.

The rebuilt patch has 13 commits, one change each. The default changes and the console filter are dropped, and the sub-page MMIO fix is a backport of the upstream Xen fix. Every spec patch applies with `--fuzz=0`. It was tested with builds and a test harness only, and not booted on real hardware.

### [`qubes-app-linux-split-gpg.patch`](qubes-app-linux-split-gpg.patch)

Upstream fixed the header-read bug, QSB04-OOB, itself on 30 November 2026 in commit `9502b1c` ("Fix OOB write in process_in"). So the first patch no longer applied.

The patch is rebuilt on upstream 2.0.88 with only the trust-option change (QSB04-TRUST): `--trusted-key` is no longer allowed, and `--trust-model` accepts only always, direct and auto, in any case. sops passes `--trusted-key` on every encryption and keeps working, because `gpg-client-wrapper` passes `--always-trust` in its place, which stores nothing. 14 tests run real GnuPG. The rejection tests and the sops test fail on 2.0.88 and pass after the change, and the rejection tests fail again when the new check is removed. Two code reviews found problems in earlier rebuilds: client tests that could pass by accident, sops broken, and wrong GnuPG details. All are fixed ([evidence](../verification/adversarial-review/second-pass/patch-evidence/qubes-app-linux-split-gpg/summary.md)). The `--trusted-key` change is now open upstream as [qubes-app-linux-split-gpg#125](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/125).

### [`qubes-core-qubesdb.patch`](qubes-core-qubesdb.patch)

The first version counted qube and dom0 writes against the same entry, data size and watch limits. A qube that filled them could block dom0's writes or make the daemon exit. The test harness was built without `-Werror`.

The rebuilt patch has 8 commits, one change each. Only what the qube itself wrote counts against its limits (16384 entries, 16 MiB of values). dom0's own writes are never refused, and a qube over its limit gets an error reply while the daemon keeps serving it. The daemon stops handling new messages from a qube until it resumes reading replies. The test program builds with `-Wall -Wextra -Werror` and sanitizers, and the test of each commit fails before it and passes after it ([evidence](../verification/adversarial-review/second-pass/patch-evidence/qubes-core-qubesdb/summary.md)). The limit sizes were not reviewed. A related size limit is now open upstream as [qubes-core-qubesdb#88](https://github.com/QubesOS/qubes-core-qubesdb/pull/88).

## Still withdrawn

`qubes-app-linux-tor.patch` is removed for good. The claim it addressed (XSW-12d) was retracted: the package is not shipped in Qubes 4.3, and its hook fails closed.

`qubes-manager.patch` is withdrawn and not repaired. A reviewer showed with real Qt that it makes normal lines of the backup restore log show `&#x27;` where a quote character belongs. It also leaves the restore error dialog unescaped, in `qubesmanager/restore.py:204-206` ([review](../verification/adversarial-review/second-pass/k4-fable.md)). The claims it addressed, DOM0-BOM-03 and DOM0-BOM-05, have no demonstrated security impact, and DOM0-BOM-08 was retracted.

The reviews behind each entry are in the [second-pass ledger](../verification/adversarial-review/07-second-pass-hostile-review.md) and in the reviewer answers in [`verification/adversarial-review/second-pass/`](../verification/adversarial-review/second-pass/README.md).

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
