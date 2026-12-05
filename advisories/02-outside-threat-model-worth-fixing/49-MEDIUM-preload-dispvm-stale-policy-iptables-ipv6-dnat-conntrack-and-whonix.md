# Your network settings can take effect later than you expect: preloaded disposables, IPv6-off rules, DNS redirects after a VPN switch, and Whonix hardening — not a Qubes security bulletin

On a fresh Qubes OS 4.3.2 install with enough memory, one disposable is started in the background ahead of time ("preloaded"), and if you then tighten the firewall rules or tags of its disposable template, that already-running disposable keeps the old, more permissive rules until it has been used; this and the smaller network issues below need a settings change or a non-default set-up and never let a qube cross a boundary on its own, but they can make your settings take effect later than you think.

| | |
|---|---|
| **Classification** | Outside the Qubes security-bulletin bar (`02-outside-threat-model-worth-fixing`). MEDIUM for preloaded disposables (unchanged from the earlier rating), LOW for everything else. **Both required hostile reviews were completed for this lane** and both placed all items outside the bulletin bar. |
| **Who is affected** | People who tighten a disposable template's firewall or tags while preloading is on; NetVM and VPN qubes when their DNS servers change; qubes with IPv6 turned off (the default); Whonix users of non-default modes and example profiles. No qube can trigger any of these on its own. |
| **How it was proven** | The base preloaded-disposable bug was shown **live** earlier ([Trace 09](../../traces/09-live-preloaded-disposables-keep-old-firewall.txt)). Everything new in this round was shown below the live tier: Admin API and disposable unit tests, a simulation of `QubesVM.start()` with a fake libvirt, and packet tests in **Linux network namespaces on the lab host** (real `nft`, `conntrack` and the real Qubes scripts and rule files, but kernel 7.0 and veth pairs — not a Qubes kernel and not a Qubes VM). |
| **Reviews** | `anthropic/claude-fable-5-2` and `google/gemini-4-carbon`, both completed; they refuted two findings, removed half of a third, and found regressions in several first patches. A final `gemini-4-carbon` cross-check of Fable's proposed corrections passed the IPv6-off and DNS ones and asked for more work on the preload, `start()`, `onion-grater` and `whonix-firewall` ones. See the [ledger](../../verification/verified-patches/post-saturation/README.md). |
| **Fixes** | Staged under [`patches/verified/post-saturation/p6-qubesd-net-whonix/`](../../patches/verified/post-saturation/p6-qubesd-net-whonix/): `qubes-core-admin` (4 commits on `main`, 3 on `release4.3` — no start-cancel commit there), `qubes-core-agent-linux` (2 commits per branch, no `qubes-nmhook` change), `whonix-firewall` (3 commits) and `onion-grater` (4 commits). The staged files were still being updated to the final cross-check when this page was drafted; check them against the notes below before publishing. |
| **Retracted** | Three candidates were dropped: the `devices_denied` "bypass", the `qubes-nmhook` change, and the `anon-ws-disable-stacked-tor` brackets ([details](#retracted-and-dropped-candidates)). |

## 1. Preloaded disposables can keep an old firewall or old tags (extends an earlier finding)

**What happens.** With preloading on, Qubes starts a disposable from your disposable template (for example `default-dvm`) before you ask for one, copying the template's firewall rules and tags at that moment. If you then tighten the template — for example "Limit outgoing connections" in Qube Settings — the waiting disposable keeps the old rules in `sys-firewall`. The next file you open "in a disposable" goes to that disposable, with the old network access.

**Is it on by default?** On fresh R4.3 installs with about 15 GB of RAM or more, the installer pre-selects "Preload disposable qubes", and the Salt state then sets `preload-dispvm-max` to 1 (2 from 32 GB). Fable read this from the installer and Salt sources, and Gemini also reports `preload-dispvm-max = 1` as the 4.3.2 default; neither read it from a live dom0. Systems upgraded from 4.2 do not get it automatically. Check yours with `qvm-features dom0 preload-dispvm-max`.

**Not a new finding.** This is the same bug as the earlier preloaded-disposable item in [Advisory 01](01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md), shown live in [Trace 09](../../traces/09-live-preloaded-disposables-keep-old-firewall.txt) and fixed by the earlier `qubes-core-admin` patch. It stays outside the bulletin bar: it needs a dom0 settings change, it affects only the 1 or 2 disposables already waiting, it heals once they are used, and no qube can trigger it.

**What this round adds (unit tests, not live):**

- Stale preloads are now replaced as soon as the template's firewall or tags change, not only when one is requested.
- The first version of that change would have **stopped preloading from working at all** for the affected templates. New disposables wrongly carried extra tags — `guivm-dom0`/`audiovm-dom0` when the template uses a non-default GUI or audio qube (Gemini), or tags that dom0's `tag-created-vm-with` feature adds to every new qube (Fable) — so every preload was judged "outdated" and thrown away. Fixed by copying the GUI and audio qube settings cleanly at clone time (Gemini) and by comparing against a snapshot of the template's tags taken when the disposable was made (Fable).
- The staged patch also treats a preload as outdated once one of its temporary (`expire=`) rules has expired (Gemini). Fable considered this unnecessary because the disposable's copy of the rule expires at the same moment; it is kept as hardening and is not counted as a separate finding.

**Workaround:** the live-verified procedure in [WORKAROUNDS.md, section 10](../WORKAROUNDS.md#10-preloaded-disposables-keeping-old-firewall-and-qubesstartapp-long-app-ids) (empty the preload queue with the dom0-wide setting after you tighten a template).

## 2. `qubesd`: a cancelled qube start, a double removal, and an import during start (no security impact demonstrated)

- **Cancelled start (development branch `main` only).** On `main`, killing or shutting down a qube very early in its start could leave it stuck as "Transient"; the next start then reported success without creating a domain (simulation with a fake libvirt). The first patch fixed that but, in a narrow window both reviewers found, it could stop the qube's storage while its domain was still alive and report "Halted". Both reviews supplied corrected versions: both destroy the new domain before stopping storage and clean up the start waiter, and Fable's also narrows the catch to `Exception` and `CancelledError`. **On release 4.3 nothing can cancel a start** (Fable checked every cancel call). Fable recommended leaving these hunks out of the 4.3 patch (Gemini's corrected 4.3 patch had kept them); the staged 4.3 series leaves them out. The final cross-check also asked that the start task be cleared on every exit path and that a failing "start failed" listener cannot skip the clean-up; the staged `main` commit describes both. Simulation only; it needs a run on a real `main`-based system.
- **Double removal.** A second concurrent `admin.vm.Remove` got an obscure `KeyError` instead of "qube not found". Cosmetic.
- **Volume import while the qube starts.** Only the legacy `file` storage driver could commit an import over a qube that started meanwhile (LVM, ZFS and `file-reflink` already refuse); the fix re-checks under the start lock.

## 3. The "IPv6 is off" firewall rules are never loaded inside qubes (already known; a one-line fix breaks VPN set-ups)

**What happens.** `network/qubes-iptables` still compares with the name `ip6tables`, which stopped being used in commit `28b95535` (February 2023). So a qube with IPv6 turned off (the default) loads the normal IPv6 rules instead of the stricter "IPv6 disabled" file.

**Not a new finding,** and the effect is small. The same line is fixed by the earlier `qubes-core-agent-linux-firewall-leaks.patch` described in [Advisory 05](05-LOW-qubes-firewall-stop-and-restart-ip-leak.md). In the namespace test, a neighbour on the qube's uplink got ping replies from the qube's link-local address, and a Router Advertisement gave the qube an IPv6 address and default route. IPv6 forwarding stays off, and downstream qubes' IPv6 packets are already dropped by the anti-spoofing rules, so no traffic of another qube leaked.

**What this round adds (namespace tests):** the lane's one-line version of the fix (only the first of the earlier patch's three changes) **broke two things users rely on**: the IPv6 kill-switch line used by five popular forum VPN guides (`nft add rule ip6 qubes custom-forward …` failed with "No such file or directory"), and IPv6 inside a VPN tunnel that the qube runs itself. **Fix:** keep the earlier three-part patch (it keeps the empty `custom-input`/`custom-forward` chains and removes the `qbs-filter` table again when IPv6 is turned on later), plus `ct state established,related accept` in the IPv6-off input chain, which in the test kept the qube's own tunnel IPv6 working while pings, Router Advertisements and unsolicited connections stayed blocked. Fable proposed that last line as a maintainer decision; the staged patch includes it, and the final cross-check passed it.

## 4. A NetVM or VPN qube can keep sending one DNS flow to the old resolver after its DNS servers change

**What happens.** Qubes forwards DNS from downstream qubes (addresses `10.139.1.1` and `10.139.1.2`) to the NetVM's real DNS servers with a NAT redirect. When the servers change — for example when a VPN connects — `qubes-setup-dnat-to-ns` replaces the redirect rules, but NAT rules apply only to **new** connections. A client that keeps using the same UDP socket, or an open TCP connection to port 53, keeps reaching the old resolver.

**How far it goes (namespace test forwarding through the real Qubes rules, including the fast-path flow table):**

| Check | Before the fix | After the fix |
|---|---|---|
| Client reusing one socket, two queries after the change | both answered by the **old** resolver | both answered by the new one; old resolver saw 0 |
| Open TCP/53 connection across the change | keeps talking to the old resolver | reset |
| Established flow after the rules switched to "drop" (no resolver) | still answered | no answer |
| Query from a new socket (what normal resolvers do) | new resolver | new resolver |

No packet was shown crossing a boundary that the user's configuration promised to block, and the lane's claim "keeps leaking to the ISP's DNS after a VPN connects" was not demonstrated.

**Fix:** after replacing the rules, delete the connection-tracking entries for UDP and TCP port 53 to the two Qubes DNS addresses, and keep `nft`'s own exit status on failure (Fable's correction; the first version printed a Python traceback). `conntrack` is already a package dependency.

## 5. Whonix hardening (non-default modes and example profiles)

- **`onion-grater`** (filters what Whonix-Workstation software may say to Tor): now rejects control characters, including a NUL byte that could cut off an appended `Flags=DiscardPK` in two example profiles (the client then gets back the private key of the onion service **it just created itself** — no other workstation's data) and a bare carriage return (found by Gemini); handles case, spacing and multi-key variants of `GETINFO circuit-status` in `tor-browser-mode` (no shipped profile uses that mode); no longer crashes the client's own session on non-ASCII bytes; fixes `confs` pattern building; and adds `own-onions-only: true` for `HS_DESC` events in the `40_cwtch`, `40_haveno` and `40_onionshare` example profiles. Tested against a fake Tor only. **Depends on the earlier frontier `onion-grater` patch**: applied alone it fails at run time.
- **`whonix-firewall`:** the gateway no longer accepts Router Advertisements from Workstations on its internal interface, nor ICMPv6 redirects; in the non-default "time-sync fail-closed" mode, local users can no longer reach Tor's transparent-proxy, DNS and tunnel ports over loopback, and only the `sdwdate` user keeps its own SOCKS port 9108 (if that user does not exist, port 9108 is now closed to everyone — a gap the final cross-check found). Gemini showed the first patch could still be bypassed through the gateway's own interface addresses (`10.152.152.10:9050`, `[fd19:c33d:88bc::10]:9050`, `127.0.0.2:9108`: open → blocked after matching on the loopback interface). `ip6 nexthdr` matches were replaced with `meta l4proto` (no bypass was shown). Both reviews corrected the patch so that upstream's own dry-run test passes again (Gemini by changing the generated rule, Fable by updating the test's assertions). Real Whonix already sets `accept_ra=0` and `accept_redirects=0` through `security-misc`, so the Router Advertisement part matters only if those are changed. Namespace tests.

## Retracted and dropped candidates

- **`devices_denied` "bypass" — refuted.** The lane reported that an Admin API caller can attach a device on a qube's deny list by asking for a non-manual attach mode. This is intended behaviour: it was point 2 of `QubesOS/qubes-issues#11323`, closed by the maintainer as *"very much intentional. `devices_denied` is supposed to protect against accidental manual attach to a wrong qube"*, and the earlier pass already recorded it in [`patches/WITHDRAWN.md`](../../patches/WITHDRAWN.md) and explained it in the retracted [Advisory 19](19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md). The proposed patch also broke `qvm-device <class> attach --persistent` (on 4.3 the device was silently not attached; on `main` the tool died with `ProtocolError`). Dropped.
- **`qubes-nmhook` reacting to `down`, `reapply` and `dns-change` — dropped because it created a DNS leak.** In Fable's namespace replay, after a NetworkManager WireGuard tunnel went down, an application's DNS query was answered by the ISP's resolver with the change (1 query reached it) and got no answer without it (0 queries). The same change had already been withdrawn once from the earlier firewall patch for this reason.
- **`anon-ws-disable-stacked-tor` IPv6 brackets — refuted.** The real `systemd-socket-proxyd` (systemd 255) splits `host:port` at the last colon and passes the host to `getaddrinfo()` unchanged. The existing unbracketed form `fd19:c33d:88bc::10:9050` works; the proposed `[fd19:c33d:88bc::10]:9050` fails with "Name or service not known". Dropped.

## Am I affected? (read-only)

```bash
# dom0: is preloading on, and which disposables are waiting?
qvm-features dom0 preload-dispvm-max
qvm-features default-dvm preload-dispvm

# Any qube with IPv6 off: which IPv6 rule set is loaded?
# Affected (rules never switched): only "table ip6 qubes", no "table ip6 qbs-filter"
sudo nft list tables | grep '^table ip6'

# NetVM or VPN qube: DNS flows from downstream qubes and where they were sent
sudo conntrack -L -p udp --dport 53 2>/dev/null | grep -E 'dst=10\.139\.1\.[12]'

# sys-whonix: router-advertisement and redirect handling (expected: 0 and 0)
sysctl net.ipv6.conf.all.accept_ra net.ipv6.conf.all.accept_redirects
```

## Immediate workarounds

- **Preloaded disposables:** after tightening a disposable template, follow [WORKAROUNDS.md, section 10](../WORKAROUNDS.md#10-preloaded-disposables-keeping-old-firewall-and-qubesstartapp-long-app-ids) (live-verified).
- **DNS after a DNS-server change** (verified in network namespaces only, not on a live Qubes system): in the NetVM or VPN qube, see [WORKAROUNDS.md, section 18](../WORKAROUNDS.md#18-post-saturation-self-checks-december-2026). Do **not** add `down` or `dns-change` to `qubes-nmhook`.
- **IPv6-off rules:** no action recommended. Loading the IPv6-off file by hand would also block IPv6 inside a qube's own VPN tunnel.
- **Whonix:** keep the `security-misc` defaults shown above, and enable only the `onion-grater` example profiles you actually need.

## Verify after updating

- Preloaded disposables: the verification loop in [WORKAROUNDS.md, section 10](../WORKAROUNDS.md#10-preloaded-disposables-keeping-old-firewall-and-qubesstartapp-long-app-ids) shows the same firewall rules for every waiting disposable as for its template.
- IPv6-off qube: `sudo nft list tables` shows `table ip6 qbs-filter`, and `sudo nft list table ip6 qubes` shows only the empty `custom-input` and `custom-forward` chains.
- DNS: after a DNS change, the `conntrack` listing above shows no flow whose reply comes from the old resolver.

## Limits — what was not done

- Nothing new in this round was run on a live Qubes system; namespace tests used kernel 7.0 and veth pairs, NetworkManager and WireGuard were replaced by calling the hook by hand, and `onion-grater` was tested against a fake Tor.
- The preload default comes from installer and Salt sources, not from the live dom0.
- The `qubesd` start fixes for `main` come from a simulation with a fake libvirt.
- Package freshness of the live Qubes OS 4.3.2 lab was not checked by this lane or its reviewers.

Related earlier work: [Advisory 01](01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md), [Advisory 05](05-LOW-qubes-firewall-stop-and-restart-ip-leak.md), [Advisory 44](44-LOW-whonix-workstation-ipv6-firewall-tirdad-syncookies-replace-ips-and-key-perms.md).

Internal tracking IDs used in the review files: `P6-1` `devices_denied` (dropped), `P6-2` preloaded disposables (earlier tracker item XSW-06), `P6-3` `qubesd` start/remove/import, `P6-4` IPv6-off rules, `P6-5` DNS conntrack (its `qubes-nmhook` half dropped), `P6-6` `onion-grater`, `P6-7` `whonix-firewall`, `P6-8` IPv6 brackets (dropped).
