# Qubes OS 4.3.2 security audit: live lab results, reviews and patches

This repository holds an independent security review of Qubes OS 4.3.2. It has source reading, tests on a live Qubes OS 4.3.2 system, proposed patches, and workarounds you can apply today.

**Status on 30 November 2026: second review pass.** The 47 claims in the [second-pass ledger](verification/adversarial-review/07-second-pass-hostile-review.md) (every claim in the first pass's threat-model folder, the four VPN guide claims, the CPU claims and the Linux and Xen backend claims) were each checked again by two independent reviewers who tried to disprove them, and in the live lab where a test was possible. The other folder-02 pages were checked by one reviewer. The other 11 forum guides and the first-pass audit notes were not re-reviewed, and the new observation in row 5 below has not been reviewed yet. Where this pass and the first one differ, this pass wins. The decision and the evidence for each claim are in the [second-pass ledger](verification/adversarial-review/07-second-pass-hostile-review.md).

## Bottom line

- **No finding meets the bar for a Qubes Security Bulletin.** None was both shown end to end on a live Qubes system and accepted by both reviewers as an attack inside the Qubes threat model. Nothing here has been reported to the Qubes security team.
- **The clearest live results are leaks in two Qubes Forum VPN guides:** #19141, one of the most viewed (37,589 views), and #35168 (1,735 views). These are community setups, not Qubes code. The fail-closed setup in [WORKAROUNDS.md](advisories/WORKAROUNDS.md), section 2, stopped every leak in the same tests.
- **Of 47 claims, 1 was kept as published, 9 were downgraded, 30 were placed outside the Qubes threat model and 7 were retracted.**
- **9 patch files were withdrawn in this pass:** 7 because the reviewers found new bugs in them, 1 because upstream fixed the same bug on 30 November 2026 (Split-GPG), and 1 because its claim was retracted (Tor). 6 of the 7 with new bugs are now repaired and re-tested (Xen, Linux kernel, core-agent and its firewall-only subset, gui-daemon, QubesDB). The Qubes Manager patch stays withdrawn: a reviewer showed that it garbles normal restore messages, and the claims it addressed have no demonstrated security impact. The Split-GPG patch was rebuilt on top of upstream's fix. See [patches/WITHDRAWN.md](patches/WITHDRAWN.md).

## 1. Shown on a live Qubes OS 4.3.2 system, most important first

The lab runs Qubes OS 4.3.2 in nested KVM on AWS. dom0 and the Fedora templates were updated from the `latest` and `security-testing` repositories (dom0: `qubes-core-dom0-4.3.53`, Xen 4.19.6, kernel 6.18.64). In every test, `tcpdump` in sys-net or the test server's log decides whether traffic got out.

| # | What goes wrong | How it was shown | Inside the Qubes threat model? | Advisory | Fix or workaround, as tested |
|---|---|---|---|---|---|
| 1 | **VPN guide #35168 (namespace kill switch):** after the VPN qube's net qube is changed, the VPN qube sends client traffic outside the tunnel. | 154 and 116 leaked lines in sys-net (DNS queries, TCP connection attempts, ping) after the net qube was changed to sys-net and back; 0 before. [Trace 05](traces/05-live-vpn-guide-35168-namespace-kill-switch-after-netvm-change.txt) | Community guide, not Qubes code | [VPN guides](advisories/03-community-vpn-guides-leaks/01-HIGH-forum-vpn-netvm-guides-leak-audit.md) | `qvm-service sys-vpn disable-default-route on` plus WORKAROUNDS.md section 2: 0 leaked lines |
| 2 | **VPN guide #19141, GUI firewall method:** when the tunnel is stopped inside the VPN qube, DNS queries and pings from client qubes go out unencrypted. TCP did not leak. | 37 leaked lines in sys-net with the tunnel stopped, also after a restart of the VPN qube. The guide's strict command-line method leaked nothing. Traces [06](traces/06-live-vpn-guide-19141-gui-firewall-method-tunnel-stopped.txt), [07](traces/07-live-vpn-guide-19141-gui-method-after-vpn-qube-restart.txt), [08](traces/08-live-vpn-guide-19141-strict-command-line-method.txt) | Community guide, not Qubes code | [VPN guides](advisories/03-community-vpn-guides-leaks/01-HIGH-forum-vpn-netvm-guides-leak-audit.md) | WORKAROUNDS.md section 2: 0 leaked lines |
| 3 | **Stopping or restarting the `qubes-firewall` service** in a firewall qube lets a qube whose only rule is `drop` reach the network while the service is down. | Leaked packets in sys-net during the stop and during the restart (first pass, [trace 01](traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt)) | No: stopping the service needs root in the firewall qube | [Firewall stop and restart](advisories/02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md) | WORKAROUNDS.md section 1: nothing got out in trace 01. Repaired patch: [`qubes-core-agent-linux-firewall-leaks.patch`](patches/qubes-core-agent-linux-firewall-leaks.patch) (passes the full upstream firewall tests, including `test_006_init`) |
| 4 | **Preloaded disposables keep the old firewall** after you tighten the firewall of their disposable template. The 1 or 2 disposables preloaded before the change can still reach the network. | 2 of 2 old preloads reached the test server; a disposable made after the change was blocked. The old workaround did not help. [Trace 09](traces/09-live-preloaded-disposables-keep-old-firewall.txt) | No: it needs a dom0 settings change, and an attacker cannot trigger it | [Preloaded disposables](advisories/02-outside-threat-model-worth-fixing/01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md) | Corrected WORKAROUNDS.md section 8: 0 of 3 requests got out. Patch: [`qubes-core-admin.patch`](patches/qubes-core-admin.patch) |
| 5 | **New, not yet reviewed:** a named disposable whose firewall rule comes from its template lost it after `qubesd` was restarted in dom0. | Before the restart its request was blocked. After it, `qvm-firewall` listed `0 accept` and the request reached the test server. [Trace 10](traces/10-live-named-disposable-firewall-after-qubesd-restart.txt) | Not decided yet | None yet | Saving the rule on the named disposable itself kept it blocked after another restart (trace 10) |
| 6 | **dom0 memory balancer (`qmemman`):** a 310-digit memory value makes its parser raise `OverflowError`, which stops memory balancing. | The installed dom0 code, run directly in dom0 (first pass, [trace 04](traces/04-qmemman-310-digit-dom0-freeze.txt)). Not triggered from a running qube. | No: availability only | [qmemman and QubesDB](advisories/02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md) | WORKAROUNDS.md section 5. Patch: [`qubes-core-admin.patch`](patches/qubes-core-admin.patch) |

> **Need protection now?** [advisories/WORKAROUNDS.md](advisories/WORKAROUNDS.md) has copy-paste "Am I affected?" checks, workarounds, and commands that confirm they work.

## 2. Moved out of the Qubes threat-model folder

These were published in [`advisories/01-in-qubes-threat-model-qsb/`](advisories/01-in-qubes-threat-model-qsb/) in the first pass. The second pass moved every one of them out: it was not shown on a live system, or it needs an action that only dom0 or root can take, or it affects availability only. Each file now opens with its decision. All seven are now in [`advisories/02-outside-threat-model-worth-fixing/`](advisories/02-outside-threat-model-worth-fixing/), ranked again with the pages already there; the links below go to their new names. The first folder now holds only a [README](advisories/01-in-qubes-threat-model-qsb/README.md) that says where each page went.

| First-pass advisory | What the second pass found |
|---|---|
| [01: paranoid backup restore and `net.fake-ip`](advisories/02-outside-threat-model-worth-fixing/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md) | CRITICAL rating withdrawn. A paranoid restore keeps some settings and the `backup-restore-mgmt` tag, but the leftover Admin API rights reach only `admin.vm.List` and `admin.vm.Create.*`, and this was not shown live. `net.fake-ip` values are not validated, but they reach only that qube's own network rules. |
| [02: `qubes.StartApp` and preloaded disposables](advisories/02-outside-threat-model-worth-fixing/01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md) | The `qubes.StartApp` check fails only for app IDs longer than 37 characters, which no default template ships. Preloaded disposables: shown live, see row 4 above. |
| [03: firstboot, Whonix and Kicksecure, U2F, other dom0 fixes](advisories/02-outside-threat-model-worth-fixing/03-MEDIUM-firstboot-usb-keyboard-ignored-whonix-kicksecure-and-dom0-fixes.md) | The firstboot USB-keyboard choice is really ignored (MEDIUM), but this was not shown on a live first boot. The other items need dom0 administrator actions or non-default setups. The U2F policy claim is retracted: it is upstream's intended design. |
| [04: Split-GPG](advisories/02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md) | Both bugs are real but limited. The trust change needs the attacker's key already in the vault and does not happen on plain signing; the header bug stays inside one request's process. The advisory wrongly said the default 4.3 policy lets any qube use the vault. Not shown live. Upstream fixed the header bug on 30 November 2026 (commit `9502b1c`). |
| [05: clipboard](advisories/02-outside-threat-model-worth-fixing/04-MEDIUM-gui-daemon-stale-clipboard-injection.md) | Shown only in a test harness, and dom0 shows a notification naming the source qube. The first patch stopped copy and paste after about 24.9 days; the repaired [`qubes-gui-daemon.patch`](patches/qubes-gui-daemon.patch) works for any gap. |
| [06: firewall stop and restart](advisories/02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md) | Shown live (row 3 above), but stopping the service needs root in the firewall qube. |
| [07: qmemman and QubesDB](advisories/02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md) | Availability only. The first QubesDB patch let a qube block dom0's own writes; the rebuilt [`qubes-core-qubesdb.patch`](patches/qubes-core-qubesdb.patch) counts only the qube's own writes. |

## 3. Retracted

| Claim | Why it was retracted |
|---|---|
| U2F policy gives sys-usb too much (XSW-07) | This is upstream's intended U2F design, and the policy typo changes nothing because the default policy already denies. |
| Qubes Manager path check (DOM0-BOM-08) | The path is used only inside the qube that supplied it, and the error is already caught. |
| `qvm-connect-tcp` port parsing (XSW-11) | The tool runs inside the untrusted qube itself, and qrexec checks the port strictly. |
| Tor hook in `qubes-app-linux-tor` (XSW-12d) | The package is not shipped in Qubes 4.3, and its hook fails closed. Patch removed. |
| VPN guide #19061 leak | The guide is for Qubes 4.1 only. On 4.3 its setup fails and blocks traffic instead of leaking. |
| Hidden CPU prefetcher control, DDP (MA-03) | Qubes builds Xen so that the DOITM setting is on for every CPU, and Intel's documentation (cited by the reviewer) says this turns DDP off. |
| Lock hardening off by default (MA-05) | This is the public GhostRace issue that Xen advisory XSA-453 handled; nothing new. |
| The claim that every Qubes-owned dom0 package and the whole TCB were audited | Not true: some Qubes-built dom0 packages have no audit record, and the kernel that was read (7.3.5) is not the one dom0 runs. |
| "Every finding was challenged by multi-model adversarial review" | Not true for the first pass: at least one advisory said its hostile review was not done. |
| "All 27 patches passed -Werror sanitizer or pytest runs and equal their branches" | Not true. See [patches/WITHDRAWN.md](patches/WITHDRAWN.md) and the [ledger](verification/adversarial-review/07-second-pass-hostile-review.md). |

The remaining CPU items (MA-02, MA-04, MA-06, MA-07, MA-08) are downgraded: their code facts hold, but no security impact was shown, and the "novel" label is withdrawn.

## 4. Patches

The [`patches/`](patches/) folder has one `git format-patch` file per upstream repository.

| Status in this pass | Patch files |
|---|---|
| Rebuilt on current upstream and re-tested (each change has a test that fails before and passes after) | `qubes-core-admin`, `qubes-core-admin-client`, `qubes-core-admin-addon-whonix`, `qubes-anaconda-addon`, `qubes-desktop-linux-manager` |
| Code unchanged; author or commit message corrected | `qubes-core-admin-linux`, `qubes-mgmt-salt`, `qubes-repo-templates`, `qubes-vmm-xen-stubdom-linux` (an embedded patch header named the wrong author) |
| Unchanged from the first pass, not re-tested in this pass | `qubes-app-linux-gpg-sign`, `qubes-app-linux-split-gpg2`, `qubes-app-linux-usb-proxy`, `qubes-app-u2f`, `qubes-gui-agent-linux`, `qubes-core-qrexec`, `qubes-core-libvirt`, `qubes-linux-utils`, `qubes-mgmt-salt-dom0-update` |
| Repaired in this pass: the wrong parts removed, one change per commit, a test for each kept change that fails before and passes after | `qubes-vmm-xen-r4.3`, `qubes-linux-kernel`, `qubes-core-agent-linux`, `qubes-core-agent-linux-firewall-leaks`, `qubes-gui-daemon` (and a 4.3 backport in [`patches/backports/`](patches/backports/README.md)) |
| Rebuilt in this pass: the guest/dom0 shared limits fixed, one change per commit, each with a test that fails before and passes after | `qubes-core-qubesdb` |
| Rebuilt on upstream's fix (2.0.88): only the trust-option change, with tests that fail before and pass after | `qubes-app-linux-split-gpg` |
| Removed: claim retracted | `qubes-app-linux-tor` |
| Withdrawn: a reviewer showed a regression, and its claims have no demonstrated security impact | `qubes-manager` |

**Known limits of this patch set:**

- Twelve patch files have at least one commit that bundles several fixes. Not changed in this pass: `qubes-core-qrexec` (nine fixes in one commit), `qubes-gui-agent-linux`, `qubes-app-u2f`, `qubes-app-linux-split-gpg2`, `qubes-app-linux-usb-proxy`, `qubes-linux-utils` (commit 1), `qubes-vmm-xen-stubdom-linux` (commit 1), `qubes-core-libvirt` (commit 1) and `qubes-core-admin-linux` (commit 1). Rebuilt in this pass but still bundled: `qubes-core-admin` (commit 1, seven fixes), `qubes-core-admin-client` (commit 1, four fixes) and `qubes-core-admin-addon-whonix` (commits 1 and 3). None of them was split in this pass.
- Lint and warning markers added by the patches: in production code, one `# pylint: disable=broad-except` (`qubes-core-admin-client`, `qubesadmin/backup/dispvm.py`), one `# type: ignore[misc]` (`qubes-core-admin`, `qubes/ext/block.py`) and one `# pylint: disable=no-member` (`qubes-core-qrexec`, `qrexec/policy/parser.py`). In tests: `pylint` markers and `# noqa: ANYIO_OK` on `asyncio` imports. Three test harnesses turn off some warnings: `qubes-core-qubesdb` with `-Wno-error=sign-compare -Wno-error=unused-parameter`, `qubes-linux-kernel` with `#pragma GCC diagnostic` lines, and `qubes-gui-agent-linux` with `-Wno-missing-field-initializers -Wno-unused-parameter` for its `test-pw-module` harness. The Xen test harness passes `-Wno-unused-but-set-variable`, `-Wno-unused-local-typedefs` and `-Wno-pointer-arith`, which its comment says copy the warning flags of Xen's own build. For QubesDB the maintainer checked that the patch adds no warning (the same 12 with `-Wall -Wextra` on upstream and on the branch).
- The firewall patch changes the expected output of two upstream tests, `test_006_init` and `test_007_cleanup`, because it changes what the service does on start and stop.
- Independent code review in this pass covered the Split-GPG patch (two reviews) and the QubesDB patch (one). The other rebuilt or repaired patches were checked by their own before and after tests and by the maintainer's separate re-runs.
- A reviewer (Gemini, `k3-gemini.md`) found that the Whonix patch's policy change refuses, instead of asking about, a bare `@dispvm` call from an anon-vm qube that has no default disposable. That fails closed. The maintainer did not re-check it.
- Branches: the Xen packaging patch targets `release4.3`, the branch Qubes 4.3 ships. The kernel patch is rebased on QubesOS upstream `3510738` (kernel 7.3.6).

Every patch file left in `patches/` was applied with `git am` to its repository's current upstream branch on 30 November 2026: [git-am-check.log](verification/adversarial-review/second-pass/patch-evidence/git-am-check.log). Test logs for the rebuilt patches: [second-pass patch evidence](verification/adversarial-review/second-pass/patch-evidence/).

## 5. Who reviewed what

Each of the 47 ledger claims had two independent reviewers who were asked to disprove it: a Claude lane and a Gemini 4 Carbon lane. The folder-02 pages had one reviewer (the Claude lane, run on Claude Opus 5.5 after Fable 5.2 refused). The other 11 forum guides and the first-pass audit notes were not re-reviewed. The Claude lane was meant to be Claude Fable 5.2. Where Fable 5.2 refused a request, the same task ran on Claude Opus 5.5 or Claude Fable 5.1, and the ledger names the model in every row. The live tests were scripted and recorded in the lab by separate agents. One planned live test, of paranoid backup restore, could not be run because every model refused it.

## 6. Limits of this lab

- The lab is nested KVM on AWS, not real hardware, so the CPU side-channel items could not be tested.
- The Whonix templates could not be updated: Tor in sys-whonix never finished connecting in this lab (it stopped at 10%), so the Whonix results come from source reading only.
- Patches were tested in source trees and test harnesses. No rebuilt package was installed in the live dom0.
- VPN guide #38632 (OpenVPN) was not tested live.

## 7. Repository map

| Path | What is there |
|---|---|
| [`advisories/`](advisories/README.md) | Findings sorted by threat-model placement, and [`WORKAROUNDS.md`](advisories/WORKAROUNDS.md) |
| [`traces/`](traces/README.md) | Console traces (`.txt`) and asciinema recordings (`.cast`) from the live lab |
| [`patches/`](patches/) | Patch files, first-pass test evidence, and [`WITHDRAWN.md`](patches/WITHDRAWN.md) |
| [`verification/`](verification/) | Reviews. Second pass: the [ledger](verification/adversarial-review/07-second-pass-hostile-review.md) and the [reviewer answers and evidence](verification/adversarial-review/second-pass/README.md). First pass: [`verification/adversarial-review/`](verification/adversarial-review/06-master-adversarial-synthesis.md) |
| [`audit/`](audit/README.md) | First-pass audit notes by component |
| [`docs/aws-qubes-lab.md`](docs/aws-qubes-lab.md) | How the AWS lab is built |
| [`scripts/`](scripts/) | Lab build and dom0 automation scripts |
| [`tools/qsr/`](tools/qsr/README.md) | Security review harness: two model families look for defects, then try to disprove each other's findings ([calibration](tools/qsr/CALIBRATION.md)) |
| [`SECURITY.md`](SECURITY.md) | Disclosure policy |

The first-pass README is in the git history (commit `85a240d`).
