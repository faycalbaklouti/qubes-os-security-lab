# Withdrawn and repaired patches

The second review pass (30 November 2026) removed eight patch files from `patches/`. Six had new bugs found by the reviewers, one was overtaken by an upstream fix made the same day, and one addressed a retracted claim. Earlier versions stay in the git history: `git log -- patches/<name>.patch`.

## Repaired and back in `patches/`

Each repaired patch drops the parts the reviewers found wrong, has one change per commit, and has a test for every kept change that fails before it and passes after it. The maintainer re-ran those tests separately: [maintainer re-runs](../verification/adversarial-review/second-pass/patch-evidence/maintainer-reverify-r4/README.md).

| Patch | What was wrong in the first version | What the repaired version does |
|---|---|---|
| [`qubes-core-agent-linux.patch`](qubes-core-agent-linux.patch) and [`qubes-core-agent-linux-firewall-leaks.patch`](qubes-core-agent-linux-firewall-leaks.patch) | A change to `network/qubes-nmhook` rewrote the DNS redirect when a tunnel went down, which could send DNS to the ISP's resolver. Another change cut forwarding whenever a user firewall script exited with an error, which broke existing scripts. The full patch also carried a change for a retracted claim (`qvm-connect-tcp`). | Those three changes are removed. The firewall-only patch has 2 commits (keep forwarding filtered while `qubes-firewall` is stopped; load the IPv6-disabled rules when IPv6 is off) and passes the full upstream `qubesagent/test_firewall.py`, including `test_006_init`. |
| [`qubes-gui-daemon.patch`](qubes-gui-daemon.patch) | The new clipboard time check used a 32-bit comparison, so once the last clipboard use was more than about 24.9 days old, every copy and paste was refused. It also bundled unrelated changes. | The time check works for any gap (tested across a 46.6-day gap and the X time wrap). Split into 15 commits. A 2-commit backport for the 4.3 line is in [`backports/`](backports/README.md). |
| [`qubes-linux-kernel.patch`](qubes-linux-kernel.patch) | The netback control-ring fix turned the carrier off without disabling the interface, so the interrupt thread could loop forever (the old test hid this with a stub). The privcmd change did not fix the use-after-free it named. An embedded patch header named the Qubes security team as its author. | The netback fix disables the interface, and its test runs the real loop. The privcmd change is dropped: Qubes kernels do not build that code (`CONFIG_XEN_PRIVCMD_EVENTFD` needs `CONFIG_XEN_VIRTIO`, which `config-qubes` turns off). Authorship corrected. |
| [`qubes-vmm-xen-r4.3.patch`](qubes-vmm-xen-r4.3.patch) | Two of four commits did not apply on their own; the console filter for control characters could be bypassed across reads; it changed defaults without saying so (eager FPU switching on every CPU, a CPU feature exposed to guests, extra CPU model lists); an embedded patch header named the Qubes security team as its author. | Rebuilt as 13 commits with one change each. The default changes and the console filter are dropped; the sub-page MMIO fix is a backport of the upstream Xen fix. Every spec patch applies with `--fuzz=0`. Build and test harness only: not booted on real hardware. |
| [`qubes-app-linux-split-gpg.patch`](qubes-app-linux-split-gpg.patch) | Upstream fixed its header-read bug (QSB04-OOB) on 30 November 2026 in commit `9502b1c` ("Fix OOB write in process_in"), so the patch no longer applied. | Rebuilt on upstream 2.0.88 with only the trust-option change (QSB04-TRUST): `--trusted-key` is no longer allowed, and `--trust-model` accepts only always, direct and auto, in any case. 12 tests with real GnuPG: the rejection tests fail on 2.0.88 and pass after. A review of the first rebuild found two client tests that could pass by accident; they now fail when gpg-client does not reject the option ([evidence](../verification/adversarial-review/second-pass/patch-evidence/qubes-app-linux-split-gpg/summary.md)). |

## Still withdrawn

| Patch | Why | Status |
|---|---|---|
| `qubes-core-qubesdb.patch` | The new limits on entries, data size and watches are shared between a qube's writes and dom0's own writes, so a qube that fills them can block dom0's writes or make the daemon exit. | Repair in progress |
| `qubes-app-linux-tor.patch` | The claim it addressed (XSW-12d) was retracted: the package is not shipped in Qubes 4.3, and its hook fails closed. | Removed for good |

The reviews behind each entry: the [second-pass ledger](../verification/adversarial-review/07-second-pass-hostile-review.md) and the reviewer answers in [`verification/adversarial-review/second-pass/`](../verification/adversarial-review/second-pass/README.md).
