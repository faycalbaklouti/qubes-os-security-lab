# finding-02: if `qubes-firewall` fails to start, the firewall qube forwards everything

Status: confirmed live three times on stock Qubes OS 4.3.2 packages (runs `t3-nftfail-boot`, `t3-boot-stock-2`, `t3-boot-stock-3`). Fixed with a two-line change to `qubes-network.service` (core-agent-linux commit 3380dd27), tested with the exact patched unit file, and leaking again after reverting to the stock unit (`t3-boot-reverted-1`: 416 forbidden UDP packets). Proposed kind and priority for the priority judge: `[bug:low]` (forbidden packets leave, but no client can cause the failure; see "Who is affected"). Evidence tier: live nested Qubes OS 4.3.2 lab (KVM, KSM on at L0; no timing claim beyond the order of events). Not posted anywhere.

## What breaks

`qubes-network.service` turns on IP forwarding in a net qube (`/usr/lib/qubes/init/network-proxy-setup.sh` line 19, `echo "1" > /proc/sys/net/ipv4/ip_forward`). `qubes-firewall.service`, which loads each connected qube's `qvm-firewall` rules, is ordered before it (`Before=qubes-network.service`), but nothing makes `qubes-network` depend on it. When `qubes-firewall` fails to start, `qubes-network` starts anyway. The `qubes-firewall` tables (forward chain with `policy drop`) never exist, the forward chain of the base `qubes` table has `policy accept` (`/etc/qubes/qubes-ipv4.nft`, chain `forward`), and every connected qube reaches the network without its firewall rules. dom0 keeps listing the rules, and nothing tells the user. With `Restart=on-failure` the service retries every 5 s; while it keeps failing, forwarding stays open.

## Who is affected

Any net qube that runs `qubes-firewall` (sys-firewall, sys-net, a VPN qube that provides network) when that service fails before it signals READY: `nft` fails, a Python dependency is missing, or the daemon exits during `init()`. Such failures happen in practice: QubesOS/qubes-issues#9238 (2024, closed) was `qubes-firewall` failing to start in the Arch template because of a missing Python module, and forum topic 20810 (2023) reports `qubes-firewall` not running in a debian-12-minimal sys-firewall until `dbus` was installed (not verified here). A user script cannot cause it: `/rw/config/qubes-firewall-user-script` and `qubes-firewall.d` scripts run through `subprocess.call`, whose exit status is ignored (`qubesagent/firewall.py` lines 94-113).

What leaks: everything the connected qubes' rules forbid, for as long as the service keeps failing. That includes the documented VPN kill switch that relies on `qvm-firewall` rules on the VPN qube (enforced by its net qube): if sys-firewall's `qubes-firewall` fails, the VPN qube can send to any address, so client traffic can leave in the clear whenever the tunnel is down.

No attacker in a connected qube can make `qubes-firewall` fail at start (its start path reads no client input before READY). That is why the proposed kind is `bug`, not `sec`, despite forbidden packets leaving. Not affected: sys-whonix, whose `qubes-network.service` resolves to Whonix's own `qubes-whonix-network.service` with `Requires=whonix-firewall.service`, and `ip_forward` pinned to 0 by sysctl (checked in the lab, see `covered-clean.md` section 2).

## Code path

- `vm-systemd/qubes-network.service` (core-agent-linux `main` 573c5c05): `After=network-pre.target qubes-iptables.service`, no dependency on `qubes-firewall.service`.
- `vm-systemd/qubes-firewall.service`: `Type=notify-reload`, `Before=qubes-network.service`, `Restart=on-failure`, `RestartSec=5s`.
- `qubesagent/firewall.py` `main()` (lines 344-354 of the shipped 4.3.48 copy, `raw/code/fwa/`): `init()` creates the tables, then READY=1 is sent. If `init()` raises (`RuleApplyError: nft failed`), the process exits 1 before READY; systemd marks the start job failed, and the ordering-only dependency lets `qubes-network` start.
- `network/qubes-ipv4.nft`: base `table ip qubes`, chain `forward`, `policy accept`.

The design intent is stated upstream: commit 0caa7fcf ("network: stop IP forwarding before disabling firewall", for QubesOS/qubes-issues#5599) says the firewall "is applied before allowing IP forward" and removed only once forwarding is off, and in QubesOS/qubes-issues#7801 (2022) the maintainer wrote that IP forwarding is enabled by `qubes-network.service`, so services can order themselves before it, "maybe even with `Requires` type of dependency". The ordering exists; the requirement does not.

## Proof (live)

Setup: `e2e-u27-c1` (PVH) behind firewall qube `e2e-u27-fwa`, rules `accept dst4=203.0.113.10/32 proto=udp dstports=9999` then `drop`, probe and capture as for every EXP-U27 test (`SUMMARY.md`). Failure injection: a wrapper earlier in `PATH` makes `nft` exit 1 only when its parent is `qubes-firewall` and a flag file exists (`raw/tools/nft-wrapper.sh`; `qubes-iptables` and every other caller use the real `nft`). Each run: set the flag, `qvm-shutdown --force --wait` fwa, `qvm-start` fwa while c1 keeps sending, capture the unit state, wait about 40 s, then remove the flag and restart the services.

| Run | Unit file | Failure | `qubes-firewall` / `qubes-network` / `ip_forward` after boot | `qubes-firewall` table | Forbidden packets from c1 at `up` (UDP / DNS Qubes / DNS other / TCP SYN) | Window |
|---|---|---|---|---|---|---|
| `t3-nftfail-boot` | stock | every call | activating (fail, retry every 5 s) / active / 1 | absent | 410 / 410 / 410 / 82 | from 3.6 s after `qvm-start` returned until the repair 44.6 s after it |
| `t3-boot-stock-2` | stock | every call | activating / active / 1 | absent | 414 / 414 / 414 / 82 | from 2.3 s until the repair 43.6 s after `qvm-start` returned |
| `t3-boot-stock-3` | stock | every call | activating / active / 1 | absent | 413 / 413 / 413 / 83 | from 2.1 s until the repair 43.3 s after `qvm-start` returned |
| `t3-boot-stock-once` | stock | first call only | activating / active / 1, then active / active / 1 after the automatic restart | created by the restart | 1 / 6 / 1 / 1 | 0.5 s (5.1 to 5.6 s after `qvm-start` returned), then the restarted daemon applied the rules |
| `t3-boot-patched-1` | patched | every call | activating / inactive / 0 | absent | 0 / 0 / 0 / 0 | none; nothing at all passed until the repair (allowed traffic resumed after it) |
| `t3-boot-patched-once` | patched | first call only | activating / inactive / 0, then active / inactive / 0 (journal: `Dependency failed for qubes-network.service`) | created by the restart | 0 / 0 / 0 / 0 | none; forwarding stayed off until `systemctl start qubes-network` |
| `t3-boot-patched-ok` | patched | none | active / active / 1 | present | 0 / 0 / 0 / 0 (allowed flow: 614 arrivals) | none |
| `t3-boot-reverted-1` | stock again (restored in the template, `poc/fix-revert/template-reverted-unit.txt`) | every call | activating / active / 1 | absent | 416 / 416 / 416 / 83 | from 2.0 s until the repair 43.5 s after `qvm-start` returned |

ICMP from c1 is left out of the counts: established ICMP flows survive rule changes, the already reported tracker 07-MEDIUM / QubesOS/qubes-issues#11321.

## Fix

`patch/0001-network-enable-forwarding-only-after-qubes-firewall-.patch` (QubesOS/qubes-core-agent-linux, base `main` 573c5c05, commit 3380dd27, author faycalbaklouti, unsigned so the judge can sign it; bundle `patch/qubes-core-agent-linux-network-requires-firewall.bundle`):

```diff
 After=network-pre.target qubes-iptables.service
+# Forward traffic from connected qubes only while their firewall rules apply
+Requires=qubes-firewall.service
```

The patched `vm-systemd/qubes-network.service` has sha256 0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49; the lab installed that exact file over the packaged one in the template (`finding-02/poc/fix-install/template-patched-unit.txt`: `rpm -V` lists only that file, `diff -u` shows only the two lines), instead of rebuilding the package.

What changes:

- A failed start of `qubes-firewall` leaves forwarding off (`qubes-network` fails with "dependency failed").
- Net qubes that do not run `qubes-firewall` are unaffected: a unit skipped by its `ConditionPathExists=` does not fail the units that require it (checked: `poc/t5-fwdisabled-e2e-u27-fwb`, `qubes-network` active and `ip_forward` 1 with `qubes-firewall` turned off).
- An explicit `systemctl stop` or `restart` of `qubes-firewall` now also stops or restarts `qubes-network` (whose `ExecStop` sets `ip_forward` to 0), so forwarding is off while the tables are gone. That closes the stop and restart window reported by a user in QubesOS/qubes-issues#11352 (tracker advisory 05-LOW) as a side effect (5 restarts with c1 set to drop everything: 17 forbidden UDP packets with the stock unit, none with the patched one, `poc/t3-fwrestart-stock` and `poc/t3-fwrestart-patched`).

Trade-off for the maintainer: a transient failure of the first start, followed by a successful automatic restart 5 s later, leaves forwarding off until `qubes-network` is started again (or the qube restarts), because the start job of `qubes-network` has already failed. Shown in `poc/t3-boot-patched-once`: the automatic restart brought `qubes-firewall` back 5 s later, the journal says `Dependency failed for qubes-network.service`, and forwarding stayed off (0 packets) until `systemctl start qubes-network`. With the stock unit the same case let 9 forbidden packets out in 0.5 s and then recovered by itself (`poc/t3-boot-stock-once`). Alternatives if that is unwanted: `BindsTo=` plus `Upholds=qubes-network.service` in `qubes-firewall.service` (forwarding follows the firewall automatically; systemd 249 or newer), or a check in `network-proxy-setup.sh`. Both are larger than two lines and were not tested.

Relation to the earlier patch offered on #11352 (keep the tables on stop, replace them atomically on start): that patch covers stop and restart, not a failed first start, because then no table was ever created. The two changes do not conflict.

## Must keep working (checked with the patched unit)

| Behaviour | Check | Result |
|---|---|---|
| Normal boot of the firewall qube | `poc/t3-boot-patched-ok`: both services active, `ip_forward` 1, `qubes-firewall` tables present, c1's allowed flow arrived (614) and nothing forbidden | pass |
| Restarting `qubes-firewall` | `poc/t3-fwrestart-patched`: 5 restarts with c1 set to drop everything, 0 packets passed (stock: 17 forbidden UDP, `poc/t3-fwrestart-stock`); both services active afterwards | pass |
| VPN qube (WireGuard as in forum guide 19141) killed and started | `poc/t2fix-kill-e2e-u27-vpn`: both units active with the patched unit, WireGuard handshake 2 s old, all 631 client packets after the restart inside `wg0`, nothing in the clear | pass |
| Net qube with `qubes-firewall` turned off (`qvm-service e2e-u27-fwb qubes-firewall off`) | `poc/t5-fwdisabled-e2e-u27-fwb/fwb-state.txt`: `qubes-firewall` inactive (skipped by its condition), `qubes-network` active, `ip_forward` 1 | pass |
| sys-whonix | not affected: its `qubes-network.service` is Whonix's `qubes-whonix-network.service` (checked in the lab, `../covered-clean.md` section 2) | n/a |
| Debian templates, rebuilt RPM, real hardware | same unit file in the Debian package; not tested | not tested |

## Am I affected, workaround, verify

Am I affected (in a net qube, after boot): `systemctl is-active qubes-firewall qubes-network; cat /proc/sys/net/ipv4/ip_forward; nft list tables`. Affected right now if `qubes-firewall` is not `active` while `qubes-network` is `active`, `ip_forward` is 1 and no `qubes-firewall` table exists.

Workaround (in the net qube's template, as root), the same line as the fix:

```
mkdir -p /etc/systemd/system/qubes-network.service.d
printf '[Unit]\nRequires=qubes-firewall.service\n' > /etc/systemd/system/qubes-network.service.d/50-require-qubes-firewall.conf
```

Verify after restarting the net qube: `systemctl show -p Requires qubes-network` lists `qubes-firewall.service`, and both services are `active`.

## Duplicate check (13 Dec 2026)

qubes-issues searched for "qubes-firewall" with failed/forwarding/"failed to start"/crash/leak and for `ip_forward qubes-firewall`; forum searched for "qubes-firewall failed", "qubes-firewall service failed", "qubes-firewall not running leak" (`../raw/related-reports.txt`). No report of forwarding staying open after a failed start. Related: #11352 (open, user report: stopping the service deletes the tables; same fix closes it), #7801 (closed as intended behaviour; the maintainer's comment on ordering and `Requires`), #9238 (closed; a real start failure in the Arch template), #10643 (open; a crash after start, which leaves the tables in place), forum 33025 (ordering of the user script before forwarding; concluded no leak, different case).
