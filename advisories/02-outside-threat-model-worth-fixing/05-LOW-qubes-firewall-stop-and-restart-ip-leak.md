# <a name="firewall-stopping-or-restarting-qubes-firewall-turns-its-rules-off-while-the-docs-say-it-fails-closed"></a>Firewall: stopping or restarting `qubes-firewall` turns off the rules of the qubes behind it

A firewall qube stops enforcing the per-qube firewall rules when its firewall service stops or restarts. The Qubes OS documentation says that while the service is stopped, rule changes wait and a newly started qube gets no traffic. If qubes behind a firewall qube must stay blocked, don't stop or restart `qubes-firewall` there while they run.

The behavior is not a security vulnerability, because no attacker is involved. Stopping or restarting the service takes root, or an administrator, in the firewall qube, and nothing in a qube behind it can cause it. A reader can take the [Qubes OS firewall documentation][fwdoc] to mean that connected qubes keep their rules, and then leave blocked qubes unblocked. So the question is worth settling. Whether to change the code or the documentation is the maintainers' call.

| Status | 15 December 2026 |
|---|---|
| Severity | No security impact: nothing in a qube behind the firewall can trigger it |
| Threat model | Outside. Stopping or restarting the service needs root, or an administrator, in the firewall qube. |
| Shown by | Live on Qubes OS 4.3.2 with `tcpdump` on the outgoing interface of `sys-net`, and again on bare metal on 12 December |
| Upstream | [qubes-issues#11352][i11352], open, label `needs diagnosis` |
| Fix | Code or documentation, the maintainers' call. A tested patch exists, see [Verified fix](#verified-fix). |
| Workaround | [WORKAROUNDS.md, section 9][wa9] |

## Plain-English summary

In Qubes OS you can limit what a qube may reach with `qvm-firewall`, or in the Firewall tab of its settings. Those rules are enforced one hop upstream, inside the firewall qube (`sys-firewall`, or a VPN qube that provides network), by a service called `qubes-firewall`.

When that service stops, it deletes its own rule tables, and the remaining base rules allow forwarding. So while the service is stopped, and for a moment during every restart, the per-qube rules don't apply. The qubes behind it can reach destinations their rules block, and dom0 keeps showing the rules. In the bare-metal run on Qubes OS 4.3.2, the tables stayed in place after a `kill -9` of the service.

The [firewall documentation][fwdoc] describes a stopped service in this warning:

> The firewall rules described above only take effect if the qubes-firewall service is running in the net qube. If the service is stopped or has crashed in the net qube **changes to the firewall rules will not be implemented**. If the service is stopped and a new qube is started, the firewall will fail closed: no traffic will pass. For qubes that are *already* attached, changes to the firewall configuration will not be processed until the firewall service is restarted.

The fail-closed sentence is about a qube started while the service is stopped, which this audit didn't test. For qubes already attached, the warning says that changes wait until the service restarts. That fits a crash, after which the tables stay. The warning doesn't say clearly that a clean stop removes the rules of those qubes, which is what the tests showed. Until April 2026 the same warning said instead that a stopped or crashed service lets all traffic through without filtering ([change][docchange]).

No attacker is involved: only root, or an administrator, in the firewall qube can stop or restart the service. It matters to someone who stops or restarts the service, for example while troubleshooting, and expects blocked qubes to stay blocked. The code could keep the rules of connected qubes while the service is stopped, as already happens after a `kill -9` of the service. It could instead block new connections from every connected qube, which the tested patch below does. Or the documentation could say that a clean stop removes those rules, and then the patch can be dropped. Which one is for the maintainers to decide.

## Upstream discussion

[qubes-issues#11352][i11352] was opened by emanruse with the capture from the first version of this page. It is open, with the label `needs diagnosis`.

| Date | Comment of this audit |
|---|---|
| 12 December | Offered the live-tested stop/start patch as one option ([comment][c-offer]). |
| 14 December | Agreed that the issue is the mismatch with the documentation ([comment][c-agree]). |
| 14 December | Said that the start-up side of a question ryrona2 raised was being checked: whether a qube behind `sys-firewall` can send anything before its rules are loaded ([comment][c-check]). |
| 14 December | Posted the result of that check ([comment][c-result]). |

The result: while the firewall qube started or shut down, nothing that a connected qube's rules forbid got through. The exception is a start in which `qubes-firewall` itself fails. Forwarding still comes on then, and everything passes until the service runs. The runs and captures are in the [proof](../../proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/README.md).

On 15 December ryrona2 replied that blocking all forwarding by default seems the only safe behavior to them ([comment][c-reply]).

The same day the Qubes OS team member andrewdavidwong answered ryrona2 ([comment][c-adw]) with a sentence from the [data leaks page][dataleaks] of the documentation: "Firewalling in Qubes is not intended to be a leak-prevention mechanism." The reporter pointed out that the same page says the firewall "can fully protect" against unintentional leaks by software that isn't malicious. They also asked whether an issue about that page was open ([comment][c-eman]). In reply, andrewdavidwong wrote ([comment][c-adw2]): "Not that I'm aware of. Feel free to open one."

## Affected shipped packages

Tested on Qubes OS 4.3.2 updated from the `current` and `security-testing` repositories:

| Where | Package |
|---|---|
| Firewall qube (`fedora-44-xfce` template) | `qubes-core-agent-networking-4.3.48-1.fc44.noarch`, `nftables-1.1.6-2.fc44` |
| dom0 | `qubes-core-dom0-4.3.53-1.fc41`, `xen-runtime-4.19.6-6.fc41` |

## What happens, and when

| Question | Answer |
|---|---|
| What triggers it? | The `qubes-firewall` service inside the firewall qube is stopped or restarted. That can be you, a script, or a troubleshooting step from a guide. Nobody outside the firewall qube can trigger it. |
| What gets through? | Traffic from qubes behind that firewall qube that their rules block. In the test, a qube whose only rule was `drop` reached the internet. |
| How long? | For as long as the service is stopped. During a restart the window is short: 9 test packets passed in the first-pass run, and 8 in the bare-metal re-run. |
| What does not trigger it? | Package upgrades do not restart the service (the first review checked the package scripts). A `kill -9` of the service did not delete the tables in the bare-metal run. |
| Why is this not a security issue? | Whoever can stop the service is root in the firewall qube and controls forwarding anyway, and nothing in a qube behind it can stop it. The problem is only that the documentation doesn't say clearly what a stop does to the rules of connected qubes. |

## Step-by-step verification

Test setup: `personal` (test qube) -> `sys-firewall` -> `sys-net`. In dom0, `personal` is given a single rule, `drop`. `tcpdump` watches `eth0` inside `sys-net`, which is where traffic leaves for the outside network. `personal` sends UDP test packets to `198.51.100.77` (an address reserved for documentation) and makes one HTTP request.

What the capture shows ([`traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt`](../../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt), replay [`.cast`](../../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.cast)):

| Step | Result | Trace lines |
|---|---|---|
| Service running, rule is `drop` | `0 packets captured` | 6-12 |
| After `systemctl stop qubes-firewall` in `sys-firewall` | 2 ICMP echo requests, 1 UDP test packet, and a complete HTTP exchange ending in `HTTP/1.1 200 OK` leave `sys-net`. `qvm-firewall personal list` still shows only `drop`. | 13-40 |
| Workaround installed, service stopped again | `0 packets captured` | 49-61 |
| Service restarted repeatedly while test packets are sent every 50 ms | `9 packets captured`, in two short bursts about half a second apart | 63-90 |

Two notes on reading the trace. The line `PING: BLOCKED` in the second step means the ping got no reply. The echo requests themselves did leave `sys-net`, as the capture shows. Lines 41-48 show a different, already established connection that also matched the broad `tcp port 80` filter. It is not one of the test requests.

The bare-metal re-run of 12 December gave the same picture. With the released package, 6 of 6 packets passed after a stop and 8 during restarts. With the patch, 0 and 0 passed.

Run the same test on your own system in three terminals: [WORKAROUNDS.md, section 9][wa9].

## Verified fix

This change only makes sense if the maintainers want a stopped service to block new connections from every qube behind the firewall qube. The documentation promises no traffic only for a qube started while the service is stopped. If a stopped service is meant to leave traffic unfiltered, the documentation should say so instead and this patch can be dropped. Trade-off: established connections keep working, and users may read the blocked new ones as a network failure.

The patch is [`patches/qubes-core-agent-linux-firewall-leaks.patch`][patch]. It has 2 commits, `4463593` and `fefc33c`, which touch 6 files. The same two changes are commits 10 and 11 of the 13 in `patches/qubes-core-agent-linux.patch`.

### What it changes

On stop, the service now empties its per-qube rule chains instead of deleting its tables. The default `drop` of the tables for forwarded traffic stays in place. On start, the tables are replaced in one atomic step. The second commit loads the IPv6-disabled rules when IPv6 is off.

### The repaired version (second review pass)

The patch is the version repaired in the second review pass, on current upstream. It keeps only the stop and start fix and the IPv6-disabled rules. Two changes of the first version are removed: the one that could leak DNS when a tunnel goes down, and the one that broke existing user firewall scripts ([evidence](../../verification/adversarial-review/second-pass/patch-evidence/qubes-core-agent-linux/summary.md)). The patch changes the expected output of the upstream tests `test_006_init` and `test_007_cleanup` to the new start and stop behavior.

Both commits have successors that were verified with strict `git am` on 5 December 2026. Commit 1/2 is commit 10/12 of [`pass2-unified/qubes-core-agent-linux-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-main.patch) / [`-r43`](../../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-r43.patch), with an identical `git patch-id`. Commit 2/2, the IPv6-off rules, is superseded by commit 1/2 of [`p6-qubesd-net-whonix/qubes-core-agent-linux-main.patch`](../../patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-agent-linux-main.patch) / [`-r43`](../../patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-agent-linux-r43.patch). That one keeps the IPv6 kill-switch chains of the forum VPN guides ([Advisory 49 §3](49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md#3-the-ipv6-is-off-firewall-rules-are-never-loaded-inside-qubes-already-known-a-one-line-fix-breaks-vpn-set-ups)).

### How it was tested

The maintainer of this repository re-ran the full upstream `qubesagent/test_firewall.py` and the new `test_firewall_leaks.py` against both patch files on 30 November 2026: 26 tests and 4 subtests passed on each, `test_006_init` included ([re-runs](../../verification/adversarial-review/second-pass/patch-evidence/maintainer-reverify-r4/README.md)). For the two current commits applied with `git am` onto upstream `573c5c0`, the second review pass counted all 22 upstream and 7 new firewall tests as passing (**`29/29 PASS`**).

There are 7 new regression tests in `qubesagent/test_firewall_leaks.py`. On the unpatched code 6 of them fail. With the patch all 7 pass. This was first run against commit `6de1b6a` of the first version, and the result was recorded on 30 November 2026.

The first review replayed the generated rules with real `nft` in a throwaway network namespace: after stop, forwarding stays `policy drop`, and start runs cleanly again. The third review replayed the reworked patch the same way for qubes with IPv6 turned off.

On 12 December 2026 the stop/start commit alone was built as an RPM and tested live on bare-metal Qubes OS 4.3.2 ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b9d14f2fe64898bf1a9b111bdbe41c1c6d9f6d58/proofs/QubesOS__qubes-issues__11352/README.md)). That build has `firewall.py` + `test_firewall.py`. The separate `test_firewall_leaks.py` was left out, so no spec change is needed. With the released 4.3.48, 6 of 6 packets passed after `systemctl stop` and 8 during 5 restarts. Packets were sent every 20 ms. The 9 packets in the table above come from the first-pass run on a Qubes OS 4.3.2 install in a virtual machine. With the commit: 0 and 0, and `accept`/`drop` changes still apply while the service runs.

One side finding has no security impact: on the released package a crash followed by `Restart=on-failure` duplicates the base forward rules. The atomic `init()` of the commit avoids this.

<details>
<summary>The first version of the patch and its known problems (superseded, kept for the record)</summary>

### Known problems of the first version

The first version was commit `2e9e6da`, across 7 files. These notes describe that version, not the current patch.

On the earlier `6de1b6a` revision, `qubesagent/test_firewall.py::TestNftablesWorker::test_006_init` failed against the atomic cleanup rules. The current patch updates `test_006_init`.

The first version also bundled three other behavior changes that this advisory does not need. The current patch drops the first two and keeps the third.

If a user firewall script exits with an error, all forwarding is now blocked. The scripts are `/rw/config/qubes-firewall-user-script` and the files in `qubes-firewall.d`. The third review left this open. Existing scripts that end in a harmless failing command would lose networking, and the only warning is a desktop notification inside the qube. It needs an opt-out.

The NetworkManager hook now reacts when a connection goes down. The third review left this open too. When a NetworkManager WireGuard tunnel drops, DNS forwarding is pointed back at the normal upstream resolvers. Combined with a dom0 firewall that still allows DNS, that can create a DNS leak the unpatched code did not have. This is reasoning from source and was not replayed.

The IPv6-disabled rule file is now actually loaded when IPv6 is off, and gains empty custom chains so existing kill-switch lines for IPv6 keep working. The third review re-tested this part with `nft` and found it fixed.

A maintainer who wanted only the fix for this advisory had to take the stop and start changes in `qubesagent/firewall.py` and discuss the rest separately.

</details>

## Making a stopped service fail closed now

The workaround is a small systemd drop-in in the template of your firewall qubes. It loads a "drop everything forwarded from downstream qubes" rule whenever `qubes-firewall` stops, and removes it when the service starts. It makes a stopped service block forwarding for every qube behind the firewall qube. Use it only if that is what you want.

It is proven for the stopped service: with the drop-in installed and the service stopped, the capture shows 0 packets. The short restart window is not tested. The drop-in removes its rule just before the service starts, so a brief gap during restart may remain.

Whatever the maintainers decide, if qubes behind the firewall qube must stay blocked, don't stop or restart `qubes-firewall` while they run. Commands and the before and after test: [WORKAROUNDS.md, section 9][wa9].

## Technical details

The tables are deleted on stop in `qubesagent/firewall.py`, `NftablesWorker.cleanup()`. It runs `delete table ip qubes-firewall` and `delete table ip6 qubes-firewall`.

The base rules allow forwarding: `network/qubes-ipv4.nft`, `table ip qubes`, chain `forward`, has `policy accept`. It is visible in the live rule dump at trace lines 115-123.

The service definition is `vm-systemd/qubes-firewall.service`. It has `Type=notify-reload` and is ordered before `qubes-network.service`.

## What the reviews said

In the second review pass of 30 November 2026, one reviewer confirmed the code path and the other placed it outside the threat model. No outside trigger was found. The earlier reviews are summarized in [Review records](#review-records).

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check asked whether these firewall bugs could let a qube run code or take over an instruction pointer (`RIP`). No tested case did, before or after the fix. Unpatched, the firewall, `conntrack`, IPv6 RDNSS and VPN kill-switch bugs let unwanted packets through, but no tested case executed attacker code. The check consists of standalone test harnesses and static analysis of the code and binaries. No live Qubes OS test was run for it.

<details>
<summary>What the check covered, the proof files and the command to re-run it</summary>

`py_ast_boundary_check.py --assert-clean` on `qubesagent/firewall.py` and `qubes-setup-dnat-to-ns` found `0` `ctypes`/`eval`/`exec` and `0` `shell=True` calls. `nft` receives rules strictly over `stdin` with `shell=False`, and `conntrack` receives discrete argument arrays.

`nft --debug=netlink -c` in an isolated namespace was checked against Linux 6.18 `nft_do_chain()`. Every emitted rule writes only to the virtual registers `NFT_REG_VERDICT` and `NFT_REG_1..4`, with bounded `NF_ACCEPT`/`NF_DROP`/`NFT_JUMP` verdicts.

`43/43` tests pass with `0` shell executions and `PC_CONTROLLED = 0`.

The proof index files this result as Class A2 (memory-safe Python 3, fixed-argv scripts and declarative kernel `nf_tables` virtual registers): no tested case gave `PC` control, before or after the fix (`PC_CONTROLLED = 0`).

The proof is [`lane-14-firewall-nft-vpn.md`](../../verification/pc-control-proofs/proofs/lane-14-firewall-nft-vpn.md), with its [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-14-firewall-nft-vpn.json). The classes and the mechanism matrix `M1` to `M12` are explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-14-firewall-nft-vpn/tests/run_test.py
```

</details>

## Corrections to this page

| Date | Correction |
|---|---|
| 30 November 2026 | The second review pass moved this page out of the Qubes threat-model folder and rated it LOW. The first pass had rated it MEDIUM. Both rated it as a leak. The firewall patches were repaired. |
| 12 December 2026 | The bare-metal test of the stop/start commit was added. Earlier text said the patch had not been installed on a live system. |
| 14 December 2026 | This page used to call the behavior a leak. That was wrong, as this audit agreed with the reporter on [QubesOS/qubes-issues#11352][c-agree]. The correction changed the title, the summary, the impact, severity and threat-model lines, and the wording of the fix and workaround sections. |
| 14 December 2026 | The measured results and traces are unchanged by that correction. The file name still says "leak" so that existing links keep working. |
| 14 December 2026 | The page said that the start-up check had no result yet. The result was posted the same day and is now under [Upstream discussion](#upstream-discussion). |
| 15 December 2026 | The page said that the documentation promises a fail-closed firewall whenever the service is stopped. Its warning says that only for a qube started while the service is stopped, which this audit didn't test. For attached qubes it says that rule changes wait until a restart. The page now quotes the warning and follows it throughout. |

An earlier claim that package upgrades trigger the behavior was rejected by the first review.

## Review records

<details>
<summary>What the earlier reviews found, the ledger rows and the first-pass audit notes</summary>

The first review found the behavior real, kept it in the threat-model folder, and rated it MEDIUM instead of HIGH. It also found a defect in the first version of the script-failure change, which was then reworked. The second review did not cover this component. The third review re-tested the reworked patch at `6de1b6a`. One regression was fixed, and two points stayed open: the first two bundled changes that the fold on the first version of the patch, under Verified fix, describes. The current patch drops both.

First review: [`verification/01`](../../verification/01-fable-5-2-adversarial-qsb-review.md).

Third review: [`verification/03`](../../verification/03-fable-5-2-adversarial-did-and-vpn-review.md), section 4, items 1-3.

Second pass: rows QSB06-FW-STOP and QSB06-FW-RESTART of the [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md). The Claude reviewer confirmed the code path, and Gemini placed it outside the threat model. The behavior was shown live in the first pass ([trace 01](../../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt)).

Original first-pass audit notes: [`audit/phase2/vpn-netvm-leaks.md`](../../audit/phase2/vpn-netvm-leaks.md).

</details>

[i11352]: https://github.com/QubesOS/qubes-issues/issues/11352
[c-offer]: https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7654293522
[c-check]: https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7688371138
[c-result]: https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7695607994
[c-agree]: https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7687829732
[c-reply]: https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7728618887
[c-adw]: https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7734980171
[c-eman]: https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7736553689
[c-adw2]: https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7739812232
[dataleaks]: https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html#the-role-of-the-firewall
[docchange]: https://github.com/QubesOS/qubes-doc/commit/e029efb97f35da90f877b254fe88e19c0e34a990
[fwdoc]: https://doc.qubes-os.org/en/latest/user/security-in-qubes/firewall.html#where-are-the-rules
[wa9]: ../WORKAROUNDS.md#9-firewall-rules-not-applied-while-qubes-firewall-is-stopped-or-restarting
[patch]: ../../patches/qubes-core-agent-linux-firewall-leaks.patch

Models used: review by Claude Fable 5.2 and Gemini 4 Carbon, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
