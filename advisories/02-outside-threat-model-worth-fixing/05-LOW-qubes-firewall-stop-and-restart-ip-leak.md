# Firewall: stopping or restarting `qubes-firewall` lets blocked qubes reach the network

> **Upstream (checked 12 December 2026):** `QubesOS/qubes-issues#11352` (open, filed by emanruse, same symptom). **Corrected 12 Dec 2026:** the live-tested stop/start patch was offered there in a comment on 12 December (`issuecomment-7654293522`).

> **Second review pass (30 November 2026): moved out of the Qubes threat-model folder.** Shown live (first pass, [trace 01](../../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt)), but stopping or restarting the service needs root, or an administrator, in the firewall qube, and no outside trigger was found. **The firewall patches were repaired:** the change that could leak DNS when a tunnel goes down, and the change that broke existing user firewall scripts, were removed. The repaired [`qubes-core-agent-linux-firewall-leaks.patch`](../../patches/qubes-core-agent-linux-firewall-leaks.patch) passes the full upstream `qubesagent/test_firewall.py`, including `test_006_init`. Decisions and evidence for each claim: [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md).

| | |
|---|---|
| **Severity** | LOW in the second pass (the first pass rated it MEDIUM) |
| **Qubes threat model** | Outside, as decided in the second review pass: stopping or restarting the service needs root, or an administrator, in the firewall qube, and no outside trigger was found. Per-qube firewall rules set in dom0 stop being enforced while dom0 still shows them. |
| **How it was proven** | Live on Qubes 4.3.2 with `tcpdump` on the outgoing interface of `sys-net`: leaked packets before the workaround, 0 packets after. |
| **Hostile review** | Second pass: the Claude lane confirmed the code path, and Gemini placed it outside the threat model (ledger rows QSB06-FW-STOP and QSB06-FW-RESTART). |
| **Fix** | [`patches/qubes-core-agent-linux-firewall-leaks.patch`](../../patches/qubes-core-agent-linux-firewall-leaks.patch). Repaired in the second pass (2 commits); see [Verified fix](#verified-fix). **Strict-`git am`-verified successors (5 December 2026):** commit 1/2 = commit 10/12 of [`pass2-unified/qubes-core-agent-linux-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-main.patch) / [`-r43`](../../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-r43.patch) (identical `git patch-id`); commit 2/2 (IPv6-off rules) is superseded by commit 1/2 of [`p6-qubesd-net-whonix/qubes-core-agent-linux-main.patch`](../../patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-agent-linux-main.patch) / [`-r43`](../../patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-agent-linux-r43.patch), which keeps the forum VPN guides' IPv6 kill-switch chains ([Advisory 49 §3](49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md#3-the-ipv6-is-off-firewall-rules-are-never-loaded-inside-qubes-already-known-a-one-line-fix-breaks-vpn-set-ups)). |

## Plain-English summary

In Qubes you can limit what a qube may reach with `qvm-firewall`, or in the Firewall tab of its settings. Those rules are enforced one hop upstream, inside the firewall qube (`sys-firewall`, or a VPN qube that provides network), by a service called `qubes-firewall`.

When that service stops, it deletes its own rule tables. The remaining base rules allow forwarding. So while the service is stopped, and for a moment during every restart, qubes behind it can send traffic that your rules forbid. dom0 keeps showing the rules as if nothing changed.

This matters most to people who use `qvm-firewall` as a VPN kill switch, or to cut a qube off from the network entirely.

## Affected shipped packages

Tested on Qubes OS 4.3.2 updated from the `current` and `security-testing` repositories:

| Where | Package |
|---|---|
| Firewall qube (`fedora-44-xfce` template) | `qubes-core-agent-networking-4.3.48-1.fc44.noarch`, `nftables-1.1.6-2.fc44` |
| dom0 | `qubes-core-dom0-4.3.53-1.fc41`, `xen-runtime-4.19.6-6.fc41` |

## Real-world impact

- **What triggers it:** the `qubes-firewall` service inside the firewall qube is stopped or restarted. That can be you, a script, or a troubleshooting step from a guide. Nobody outside the firewall qube can trigger it.
- **What leaks:** traffic from qubes behind that firewall qube which your rules should block. In the test, a qube whose only rule was `drop` reached the internet.
- **How long:** for as long as the service is stopped. During a restart, the window is short but real: 9 test packets escaped while the service was being restarted.
- **What does not trigger it:** package upgrades do not restart the service (the first review checked the package scripts). The review also noted that a crash of the service does not appear to run the code that deletes the tables.
- **Why LOW:** an attacker who can already run commands as root in the firewall qube controls forwarding anyway, and no outside trigger was found. The real problem is that a routine stop or restart silently opens the firewall.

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

Run the same test on your own system in three terminals: [WORKAROUNDS.md, section 9](../WORKAROUNDS.md#9-firewall-service-stop-and-restart-leak-qubes-firewall).

## Verified fix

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

## Immediate workaround

A small systemd drop-in in the template of your firewall qubes loads a "drop everything forwarded from downstream qubes" rule whenever `qubes-firewall` stops, and removes it when the service starts.

- **Proven:** with the drop-in installed and the service stopped, the capture shows 0 packets.
- **Not tested:** the short restart window. The drop-in removes its rule just before the service starts, so a brief gap during restart may remain. Until a fixed package ships, avoid restarting `qubes-firewall` while qubes that must stay blocked are running behind it.

Commands and the before and after test: [WORKAROUNDS.md, section 9](../WORKAROUNDS.md#9-firewall-service-stop-and-restart-leak-qubes-firewall).

## Technical details

| Item | Location | Notes |
|---|---|---|
| Tables deleted on stop | `qubesagent/firewall.py`, `NftablesWorker.cleanup()` | Runs `delete table ip qubes-firewall` and `delete table ip6 qubes-firewall`. |
| Base rules allow forwarding | `network/qubes-ipv4.nft`, `table ip qubes`, chain `forward` | `policy accept`. Visible in the live rule dump at trace lines 115-123. |
| Service definition | `vm-systemd/qubes-firewall.service` | `Type=notify-reload`, ordered before `qubes-network.service`. |

## What the reviews said

- First review ([`verification/01`](../../verification/01-fable-5-2-adversarial-qsb-review.md)): real, keep in the threat-model folder, MEDIUM instead of HIGH. It rejected an earlier claim that package upgrades trigger the leak, and it found a defect in the first version of the script-failure change, which was then reworked.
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

