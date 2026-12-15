# Internal Handoff Brief for Claude Fable 5.2 Lane: Finding 2 (`[sec:low]`) — Stale `qbs-<ip>` nftables chains & attach-before-reload firewall bypass

Source verifier: `EXP-11352-ORDER-ver` (`ai-gateway/gemini/gemini-4-neon:xhigh`, 14 Dec 2026). Internal handoff only (Gemini does not write submitted patches, public issue/PR prose, or user-facing proof READMEs).

## 1. Root cause (verified on shipped Qubes OS 4.3.2 and upstream `main`)

Two interacting bugs leave a qube's previous (more permissive) nftables chain enforced in `sys-firewall` when a qube reconnects, restarts after tightening, or reuses a deleted qube's `qid`/IP:

1. **`QubesOS/qubes-core-agent-linux` (`v4.3.48` `e1cf5585` & `main` `573c5c05`, identical):**
   - `qubesagent/firewall.py` never deletes or flushes a qube's `qbs-<ip>` chain when that qube detaches, shuts down, or is removed.
   - When `apply_rules_family(source, rules, family)` (`qubesagent/firewall.py:619-643`) handles a QubesDB update for an IP already in `self.chains[family]`, it skips `create_chain()` (lines 631–632) and calls `prepare_rules(chain, rules, family)` (line 634) **before** `run_nft(nft)` (line 635).
   - For a **fresh** IP, `create_chain()` installs an empty chain (`qubes-forward -> qbs-<ip> {}`), which falls through to `chain forward { policy drop; }` — fail-closed during `prepare_rules()`.
   - For a **previously seen** IP, the stale `qbs-<ip>` chain (e.g. `{ accept }`) remains active in nftables during the entire synchronous `socket.getaddrinfo()` call in `resolve_dns()` (`firewall.py:137-154`, `555-560`) — taking seconds on slow/VPN/Tor DNS or up to ~20 s on DNS timeout before the `RuleParseError` fallback (`firewall.py:313-318`) finally installs `drop`.
2. **`QubesOS/qubes-core-admin` (`v4.3.53` `16d5a733` & `main` `a9419362`):**
   - `qubes/vm/mix/net.py:on_property_set_netvm()` (`L649-L656` on v4.3.53, `L645-L652` on `main`) calls `self.attach_network()` (attaching the Xen VIF immediately) **before** `newvalue.fire_event("net-domain-connect", vm=self)` -> `reload_firewall_for_vm(vm)`.
   - Neither `on_domain_shutdown_net`, `detach_network`, `on_property_set_netvm` (`oldvalue`), nor domain removal removes `/qubes-firewall/<ip>` from the old netvm's QubesDB or signals `qubes-firewall` to delete the detached chain.
   - `qubes/app.py:get_new_unused_qid()` (`L906-L911` on `main`) immediately hands the lowest unused `qid` (hence the exact same `10.137.0.<qid>` IP) to the next newly created AppVM.

## 2. Live bare-metal evidence (`perf2bm`, KSM off, stock Qubes OS 4.3.2)

Host: `perf2bm` (`boot_id` `2b9452b8-8c8e-474c-81a2-e988c10e27da`, kernel `6.18.64-1.qubes.fc41.x86_64`, Xen `4.19.6`, `ksm_run=0`, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-agent-networking-4.3.48-1.fc44`, `rpm -V` clean). Raw files: `/srv/qubes-lab/runs/completion-20261212/EXP-11352-ORDER-ver/raw/perf2bm/11352ov/logs4/`.

Probe: client sends every 20 ms on fresh sockets: 1 allowed UDP (`203.0.113.10:9999`), 1 blocked UDP (`198.51.100.77:53531`), 1 blocked UDP (`198.51.100.78:53531`), and every 5th round 1 blocked TCP SYN (`198.51.100.77:80`). Upstream observer captures on `AF_PACKET` before netfilter.

| Run | Scenario | `qbs-<ip>` during lookup/queue | Blocked leaked (`UDP .77 / UDP .78 / TCP SYN`) | Leak span | `qbs-<ip>` after |
|---|---|---|---|---|---|
| `F2-1` | Control: fresh `fw2` (no stale chain), `dsthost=allow.example.com` (2.5s resolving DNS) + `drop`, `none -> fw2` | empty (`policy drop`, `f2-1-during.txt`) | `0 / 0 / 0` | none | `203.0.113.10:9999 accept; reject` (`f2-1-after.txt`) |
| `F2-2` | Stale `fw1` (old `accept`), `c1` tightened on `fw2` to `dsthost=allow.example.com` (2.5s resolving DNS) + `drop`, `fw2 -> fw1` | `accept; reject` (`f2-2-fw1-during.txt`) | **`121 / 121 / 24`** (266) | 2.44 s (`0.02s..2.46s`) | `203.0.113.10:9999 accept; reject` (`f2-2-fw1-after.txt`) |
| `F2-3` | Stale `fw1` (old `accept`), `c1` tightened on `fw2` to **pure-IP** (`203.0.113.10:9999 accept; drop`), `fw1` busy 3.0s resolving `10.137.0.99` `dsthost=busy.example.com`, `fw2 -> fw1` | `accept; reject` (`f2-3-fw1-during.txt`) | **`127 / 127 / 26`** (280) | 2.56 s (`0.02s..2.58s`) | `203.0.113.10:9999 accept; reject` (`f2-3-fw1-after.txt`) |
| `F2-4` | Stale `fw1` (old `accept`), `c1` **halted**, tightened while halted to `dsthost=slowboot.example.com` (12s DNS) + `drop`, `qvm-start c1` (**no netvm switch**) | `accept; reject` (`f2-4-fw1-during.txt`) | **`286 / 286 / 57`** (629) | 5.83 s (until `c1` halted) | (fw1 restarted for F2-5) |
| `F2-5` | Deleted qube `qid`/IP reuse: `old` (`qid=22`, `10.137.0.22`, `accept`) removed -> brand-new `new` (`qid=22`, `10.137.0.22`) given strict `dsthost=allow.example.com` + `drop` before ever connecting to `fw1` -> `none -> fw1` | `accept; reject` (`f2-5-fw1-after-delete.txt`, `f2-5-fw1-during.txt`) | **`237 / 237 / 48`** (522) | 4.78 s (`0.18s..4.96s`) | `203.0.113.10:9999 accept; reject` (`f2-5-fw1-after.txt`) |

Control check with pure-IP rules on an idle firewall qube: `0 / 0 / 0` in 3/3 runs (`logs/events.log` `S4a-1..3`, matching `EXP-11352-ORDER`'s 10/10 `D2-stale-*`).

## 3. Security grounds & duplicate check

- **Tag:** `[sec:low]` (bounded time window; requires prior permissive chain for the same IP on the still-running firewall qube plus slow DNS or busy `qubes-firewall`; parallel to `QubesOS/qubes-core-admin#1036`).
- **Four grounds:** (1) Attacker: software inside the restricted AppVM (unintentional leak by non-malicious software or outbound packets from compromised software); (2) Boundary: per-qube firewall enforcement in `sys-firewall` between the AppVM and upstream networks; (3) Precondition: `sys-firewall` previously served that IP with permissive rules, rules are later tightened (or a new restricted AppVM reuses a deleted qube's `qid`/IP), and DNS latency or a busy `qubes-firewall` delays replacing the stale chain; (4) Demonstrated: 121–286 blocked UDP pairs and 24–57 blocked TCP SYNs leaked over 2.4–5.8 s across four distinct stock scenarios vs `0/0/0` on a fresh firewall qube.
- **Duplicates:** Related to `QubesOS/qubes-issues#6733` ("Firewall rules are not cleaned up", filed 2021-06-24 against R4.0, auto-closed `eol-4.0` on 2025-01-18 without a fix). No open issue or PR exists on `QubesOS/qubes-issues`, `QubesOS/qubes-core-admin`, `QubesOS/qubes-core-agent-linux`, `submissions.md`, or `JUDGE-QUEUE`.

## 4. Candidate minimal maintainer-view fixes for Fable 5.2 + submission council to evaluate

1. **In `qubes-core-agent-linux` (`qubesagent/firewall.py`):**
   - Look closely at the trade-off before deciding:
     - Flushing `qbs-<ip>` to empty/drop *before* `prepare_rules()` on **every** `handle_addr()` would temporarily drop new connections during a normal `SIGHUP` DNS reload for an already-running qube (existing `ct state established,related accept` in `forward` still preserves established connections, though new flows during DNS lookup would drop).
     - Better / cleaner owner of state: **delete the detached/stopped qube's chain and QubesDB `/qubes-firewall/<ip>/` entry when the qube disconnects or halts** (the exact thing `#6733` asked for!), OR handle deletion cleanly in `qubesagent/firewall.py` when `/qubes-firewall/<ip>` is removed (e.g. watch removal or empty/absent `policy` -> delete `qbs-<ip>` and remove from `self.chains[family]`, AND delete the `qubes-forward` jump rule for that IP — wait: check `qubes-firewall`'s `handle_addr` / `read_rules` and `vif-route-qubes offline` too!).
   - Note also: in `qubes-core-admin` (`qubes/vm/mix/net.py`):
     - In `on_property_set_netvm()`, firing `net-domain-connect` (`reload_firewall_for_vm`) **before** `self.attach_network()` aligns live netvm switching with `on_pre_spawn()` (which already writes rules before domain creation).
     - Cleaning up `/qubes-firewall/<ip>/` in `oldvalue` on `property-set:netvm`, `domain-shutdown`, and `domain-delete` (taking care not to break two VMs if manually sharing an IP — check `#1011` — and ensuring `qubes-firewall` treats a removed `/qubes-firewall/<ip>` as chain deletion rather than `RuleParseError` notify-send spam!).
   - Follow `qubes-code-quality` (read `references/repos/qubes-core-admin.md` and `references/repos/qubes-core-agent-linux.md`), run three-arm live proof on stock/patched/reverted packages, write issue + PR + proof README on Claude Fable 5.2, and complete the submission council before queueing.
