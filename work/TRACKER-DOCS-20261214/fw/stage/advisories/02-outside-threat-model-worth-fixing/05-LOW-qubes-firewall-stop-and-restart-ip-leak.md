# Firewall: stopping or restarting `qubes-firewall` turns its rules off, while the docs say it fails closed

> **Corrected 14 December 2026: a mismatch between the documentation and the service, not a leak.** This page used to call the behaviour a leak, and that was wrong, as we agreed with the reporter on [QubesOS/qubes-issues#11352](https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7687829732). No attacker is involved: stopping or restarting the service takes root, or an administrator, in the firewall qube, and nothing in a qube behind it can cause it. What remains is that the [Qubes firewall documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/firewall.html#where-are-the-rules) says a stopped service fails closed, while the service turns its rules off when it is stopped or restarted. Whether to change the code (the tested patch below) or the documentation is the maintainers' call. If a stopped service is meant to leave traffic unfiltered, the documentation should say so and the patch can be dropped. This correction changed the title, the summary, the impact, severity and threat-model lines, and the wording of the fix and workaround sections. The measured results and traces are unchanged. The file name still says "leak" so that existing links keep working.

> **Upstream (checked 14 December 2026):** `QubesOS/qubes-issues#11352` (open, `needs diagnosis`), opened by emanruse with the capture from this page's first-pass version. On 12 December we offered the live-tested stop/start patch there as one option (`issuecomment-7654293522`). On 14 December we agreed that the issue is the mismatch with the documentation (`issuecomment-7687829732`). We also said we are checking the start-up side of a question ryrona2 raised: whether a qube behind `sys-firewall` can send anything before its rules are loaded (`issuecomment-7688371138`). That check has no result yet.

> **Second review pass (30 November 2026): moved out of the Qubes threat-model folder.** Shown live (first pass, [trace 01](../../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt)), but stopping or restarting the service needs root, or an administrator, in the firewall qube, and no outside trigger was found. **The firewall patches were repaired:** the change that could leak DNS when a tunnel goes down, and the change that broke existing user firewall scripts, were removed. The repaired [`qubes-core-agent-linux-firewall-leaks.patch`](../../patches/qubes-core-agent-linux-firewall-leaks.patch) passes the full upstream `qubesagent/test_firewall.py`, including `test_006_init`. Decisions and evidence for each claim: [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md).

| | |
|---|---|
| **Severity** | No security impact: nothing in a qube can trigger it (corrected 14 December 2026). The second review pass rated it LOW and the first pass MEDIUM, both as a leak. |
| **Qubes threat model** | Outside: stopping or restarting the service needs root, or an administrator, in the firewall qube, and nothing outside it can trigger it. While the service is stopped or restarting, the per-qube rules set in dom0 don't apply, although dom0 still shows them and the documentation says no traffic passes. |
| **How it was proven** | Live on Qubes 4.3.2 with `tcpdump` on the outgoing interface of `sys-net`: packets from a qube whose only rule is `drop` passed while the service was stopped, and 0 passed with the workaround. Bare-metal re-run on 12 December: 6 of 6 after a stop and 8 during restarts with the released package, 0 and 0 with the patch. |
| **Hostile review** | Second pass: the Claude lane confirmed the code path, and Gemini placed it outside the threat model (ledger rows QSB06-FW-STOP and QSB06-FW-RESTART). |
| **Fix** | Code or documentation, the maintainers' call. Code: [`patches/qubes-core-agent-linux-firewall-leaks.patch`](../../patches/qubes-core-agent-linux-firewall-leaks.patch). Repaired in the second pass (2 commits); see [Verified fix](#verified-fix). **Strict-`git am`-verified successors (5 December 2026):** commit 1/2 = commit 10/12 of [`pass2-unified/qubes-core-agent-linux-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-main.patch) / [`-r43`](../../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-r43.patch) (identical `git patch-id`); commit 2/2 (IPv6-off rules) is superseded by commit 1/2 of [`p6-qubesd-net-whonix/qubes-core-agent-linux-main.patch`](../../patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-agent-linux-main.patch) / [`-r43`](../../patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-agent-linux-r43.patch), which keeps the forum VPN guides' IPv6 kill-switch chains ([Advisory 49 §3](49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md#3-the-ipv6-is-off-firewall-rules-are-never-loaded-inside-qubes-already-known-a-one-line-fix-breaks-vpn-set-ups)). |

## Plain-English summary

In Qubes you can limit what a qube may reach with `qvm-firewall`, or in the Firewall tab of its settings. Those rules are enforced one hop upstream, inside the firewall qube (`sys-firewall`, or a VPN qube that provides network), by a service called `qubes-firewall`.

When that service stops, it deletes its own rule tables, and the remaining base rules allow forwarding. So while the service is stopped, and for a moment during every restart, the per-qube rules don't apply: qubes behind it can reach destinations their rules block, and dom0 keeps showing the rules. The [firewall documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/firewall.html#where-are-the-rules) says the opposite: if the service is stopped, the firewall fails closed and no traffic passes. Today that holds only when the service crashes, because a crash doesn't run the code that deletes the tables.

No attacker is involved: only root, or an administrator, in the firewall qube can stop or restart the service. It matters to someone who stops or restarts the service, for example while troubleshooting, and relies on the documented behaviour to keep blocked qubes blocked. Either the code or the documentation is wrong, and which one is for the maintainers to decide.

## Affected shipped packages

Tested on Qubes OS 4.3.2 updated from the `current` and `security-testing` repositories:

| Where | Package |
|---|---|
| Firewall qube (`fedora-44-xfce` template) | `qubes-core-agent-networking-4.3.48-1.fc44.noarch`, `nftables-1.1.6-2.fc44` |
| dom0 | `qubes-core-dom0-4.3.53-1.fc41`, `xen-runtime-4.19.6-6.fc41` |

## What happens, and when

- **What triggers it:** the `qubes-firewall` service inside the firewall qube is stopped or restarted. That can be you, a script, or a troubleshooting step from a guide. Nobody outside the firewall qube can trigger it.
- **What gets through:** traffic from qubes behind that firewall qube that their rules block. In the test, a qube whose only rule was `drop` reached the internet.
- **How long:** for as long as the service is stopped. During a restart the window is short: 9 test packets passed in the first-pass run, and 8 in the bare-metal re-run.
- **What does not trigger it:** package upgrades do not restart the service (the first review checked the package scripts). The review also noted that a crash of the service does not appear to run the code that deletes the tables.
- **Why this is not a security issue:** whoever can stop the service is root in the firewall qube and controls forwarding anyway, and nothing in a qube behind it can stop it. The problem is only that the behaviour and the documentation disagree.

## Step-by-step verification

Setup in the lab: `personal` (test qube) -> `sys-firewall` -> `sys-net`. In dom0, `personal` is given a single rule, `drop`. `tcpdump` watches `eth0` inside `sys-net`, which is where traffic leaves for the outside network. `personal` sends UDP test packets to `198.51.100.77` (an address reserved for documentation) and makes one HTTP request.

What the capture shows ([`traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt`](../../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt), replay [`.cast`](../../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.cast)):

| Step | Result | Trace lines |
|---|---|---|
| Service running, rule is `drop` | `0 packets captured` | 6-12 |
| After `systemctl stop qubes-firewall` in `sys-firewall` | 2 ICMP echo requests, 1 UDP test packet, and a complete HTTP exchange ending in `HTTP/1.1 200 OK` leave `sys-net`. `qvm-firewall personal list` still shows only `drop`. | 13-40 |
| Workaround installed, service stopped again | `0 packets captured` | 49-61 |
| Service restarted repeatedly while test packets are sent every 50 ms | `9 packets captured`, in two short bursts about half a second apart | 63-90 |

Two notes on reading the trace. The line `PING: BLOCKED` in the second step means the ping got no reply; the echo requests themselves did leave `sys-net`, as the capture shows. Lines 41-48 show a different, already established connection that also matched the broad `tcp port 80` filter. It is not one of the test requests.

Run the same test on your own system in three terminals: [WORKAROUNDS.md, section 9](../WORKAROUNDS.md#9-firewall-rules-not-applied-while-qubes-firewall-is-stopped-or-restarting).

## Verified fix

This change only makes sense if the maintainers want the documented behaviour, a stopped service that fails closed. If a stopped service is meant to leave traffic unfiltered, the documentation should say so instead and this patch can be dropped. Trade-off: with the patch, stopping the service blocks new connections from every qube behind the firewall qube (established ones keep working), which users may read as a network failure.

> **Second review pass:** this section describes the first version. The repaired patch (2 commits on current upstream) removes the user-script and NetworkManager-hook changes listed under "Known problems" below, keeps the stop and start fix and the IPv6-disabled rules, changes the expected output of upstream's `test_006_init` and `test_007_cleanup` to the new start and stop behaviour, and passes the full upstream `qubesagent/test_firewall.py` ([evidence](../../verification/adversarial-review/second-pass/patch-evidence/qubes-core-agent-linux/summary.md)).

[`patches/qubes-core-agent-linux-firewall-leaks.patch`](../../patches/qubes-core-agent-linux-firewall-leaks.patch) (standalone rebased commit `2e9e6da`, 7 files; full series in `patches/qubes-core-agent-linux.patch`).

The part that fixes this advisory:

- On stop, the service now empties its per-qube rule chains instead of deleting its tables. The tables' default `drop` for forwarded traffic stays in place.
- On start, the tables are replaced in one atomic step.

How it was tested:

- 7 new regression tests in `qubesagent/test_firewall_leaks.py`. On the unpatched code 6 of them fail; with the patch all 7 pass. This was run again against commit `6de1b6a` while this page was written.
- The first review replayed the generated rules with real `nft` in a throwaway network namespace: after stop, forwarding stays `policy drop`, and start runs cleanly again. The third review replayed the reworked patch the same way for qubes with IPv6 turned off.
- **Corrected 12 Dec 2026:** the stop/start commit alone (`firewall.py` + `test_firewall.py`; the separate `test_firewall_leaks.py` was left out, so no spec change is needed) was built as an RPM and tested live on bare-metal Qubes OS 4.3.2 ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b9d14f2fe64898bf1a9b111bdbe41c1c6d9f6d58/proofs/QubesOS__qubes-issues__11352/README.md)). With the released 4.3.48, 6 of 6 packets passed after `systemctl stop` and 8 during 5 restarts (packets every 20 ms; the 9 packets in the table above come from the first-pass nested-lab run). With the commit: 0 and 0, and `accept`/`drop` changes still apply while the service runs. Side finding, no security impact: on the released package a crash followed by `Restart=on-failure` duplicates the base forward rules; the commit's atomic `init()` avoids this. (Earlier text said the patch had not been installed in the live lab.)

**Known problems. Read these before applying the patch:**

1. **Historical upstream test failure now resolved:** On the earlier `6de1b6a` revision, `qubesagent/test_firewall.py::TestNftablesWorker::test_006_init` failed against the atomic cleanup rules; the current patch updates `test_006_init` so all `22/22` upstream + `7/7` new firewall tests (**`29/29 PASS`**) pass cleanly after `git am` onto upstream `573c5c0`.
2. **The patch bundles three other behaviour changes** that are not needed for this advisory:
   - If a user firewall script (`/rw/config/qubes-firewall-user-script` or a file in `qubes-firewall.d`) exits with an error, all forwarding is now blocked. The third review left this open: existing scripts that end in a harmless failing command would lose networking, and the only warning is a desktop notification inside the qube. It needs an opt-out.
   - The NetworkManager hook now reacts when a connection goes down. The third review left this open too: when a NetworkManager WireGuard tunnel drops, DNS forwarding is pointed back at the normal upstream resolvers. Combined with a dom0 firewall that still allows DNS, that can create a DNS leak the unpatched code did not have. This is reasoning from source and was not replayed.
   - The IPv6-disabled rule file is now actually loaded when IPv6 is off, and gains empty custom chains so existing kill-switch lines for IPv6 keep working. The third review re-tested this part with `nft` and found it fixed.

A maintainer who wants only the fix for this advisory should take the stop and start changes in `qubesagent/firewall.py` and discuss the rest separately.

## Making a stopped service fail closed now

A small systemd drop-in in the template of your firewall qubes loads a "drop everything forwarded from downstream qubes" rule whenever `qubes-firewall` stops, and removes it when the service starts. It gives you the documented behaviour; use it only if that is what you want.

- **Proven:** with the drop-in installed and the service stopped, the capture shows 0 packets.
- **Not tested:** the short restart window. The drop-in removes its rule just before the service starts, so a brief gap during restart may remain.

Whatever the maintainers decide, if qubes behind the firewall qube must stay blocked, don't stop or restart `qubes-firewall` while they run. Commands and the before and after test: [WORKAROUNDS.md, section 9](../WORKAROUNDS.md#9-firewall-rules-not-applied-while-qubes-firewall-is-stopped-or-restarting).

## Technical details

| Item | Location | Notes |
|---|---|---|
| Tables deleted on stop | `qubesagent/firewall.py`, `NftablesWorker.cleanup()` | Runs `delete table ip qubes-firewall` and `delete table ip6 qubes-firewall`. |
| Base rules allow forwarding | `network/qubes-ipv4.nft`, `table ip qubes`, chain `forward` | `policy accept`. Visible in the live rule dump at trace lines 115-123. |
| Service definition | `vm-systemd/qubes-firewall.service` | `Type=notify-reload`, ordered before `qubes-network.service`. |

## What the reviews said

- First review ([`verification/01`](../../verification/01-fable-5-2-adversarial-qsb-review.md)): real, keep in the threat-model folder, MEDIUM instead of HIGH. It rejected an earlier claim that package upgrades trigger it, and it found a defect in the first version of the script-failure change, which was then reworked.
- Third review ([`verification/03`](../../verification/03-fable-5-2-adversarial-did-and-vpn-review.md), section 4, items 1-3): re-tested the reworked patch at `6de1b6a`; one earlier regression is fixed, two points remain open (listed above).
- The second review did not cover this component.

Original first-pass audit notes: [`audit/phase2/vpn-netvm-leaks.md`](../../audit/phase2/vpn-netvm-leaks.md).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A2 (memory-safe Python 3, fixed-argv scripts, & declarative kernel `nf_tables` virtual registers — structurally `PC_CONTROLLED = 0` pre & post)
- **What the proof shows:** In plain English: firewall, `conntrack`, IPv6 RDNSS, and VPN kill-switch bugs can let unwanted network packets through when unpatched, but they never execute attacker code or control `RIP`. `py_ast_boundary_check.py --assert-clean` on `qubesagent/firewall.py` and `qubes-setup-dnat-to-ns` confirms **`0` `ctypes`/`eval`/`exec` and `0` `shell=True` calls** (`nft` receives rules strictly over `stdin` with `shell=False`, and `conntrack` receives discrete argument arrays). Isolated-namespace `nft --debug=netlink -c` verification against Linux 6.18 `nft_do_chain()` proves all emitted rules write solely to virtual registers `NFT_REG_VERDICT` and `NFT_REG_1..4` with bounded `NF_ACCEPT`/`NF_DROP`/`NFT_JUMP` verdicts (`43/43` tests pass with `0` shell executions and `PC_CONTROLLED = 0`).
- **Proof artifacts & recorded trace:** [`lane-14-firewall-nft-vpn.md`](../../verification/pc-control-proofs/proofs/lane-14-firewall-nft-vpn.md) (JSON verdict: [`lane-14-firewall-nft-vpn.json`](../../verification/pc-control-proofs/verdicts/lane-14-firewall-nft-vpn.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-14-firewall-nft-vpn/tests/run_test.py
  ```

