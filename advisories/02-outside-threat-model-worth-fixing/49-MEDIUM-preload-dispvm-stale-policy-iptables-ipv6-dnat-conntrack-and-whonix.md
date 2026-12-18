# Network settings can take effect later than you expect: preloaded disposables, IPv6-off rules, DNS after a VPN switch, and Whonix hardening

Some network settings don't reach qubes that are already running. If you tighten the firewall rules or tags of a disposable template while preloading is on, the one or two disposables already waiting keep the old, more permissive rules until they are used. A net qube or VPN qube can also keep sending one DNS flow to its old resolver after its DNS servers change. After tightening a disposable template, [empty the preload queue](#what-to-do).

Apart from the one Whonix item described next, these are not security vulnerabilities under the Qubes OS threat model as shown. The preloaded-disposable and `qubesd` items need a settings change in dom0. They affect only disposables already waiting, and they heal once those are used. No qube can trigger them. The DNS item reaches only clients that keep one socket open, and no leak past a VPN was shown. The Whonix gaps need non-default modes or example profiles. They are still worth fixing, because each one makes a setting the user chose take effect later or less fully than expected.

One Whonix item is a security bug for users of some opt-in profiles. When one of four opt-in `onion-grater` profiles is enabled on a shared gateway such as `sys-whonix`, a compromised Whonix workstation can learn which onion services the other workstations publish and which onion addresses they look up. That breaks the isolation between workstations on one gateway. It was shown live on bare-metal Qubes OS 4.3.2 with Qubes-Whonix 18 and the shipped `onion-grater` 3:14.4-1, and reported to Whonix on 16 December 2026. It is in this folder because the profiles are opt-in: the default profile doesn't allow these events.

| Status | 18 December 2026 |
|---|---|
| Rating | MEDIUM on this tracker's scale for preloaded disposables, LOW for the rest |
| Threat model | Outside as shown, except the opt-in `onion-grater` profiles above |
| Shown by | Preloaded disposables live on stock `qubes-core-dom0-4.3.53`, and the `onion-grater` leak live on bare-metal Qubes-Whonix 18. The rest in unit tests, a simulation and Linux network namespaces. |
| Fix | Patches for `qubes-core-admin`, `qubes-core-agent-linux`, `whonix-firewall` and `onion-grater` in this repository |
| Upstream | Preloads: [#11372][i11372] and [`qubes-core-admin#1015`][pr1015], open and reviewed. IPv6-off rules and DNS: open issues with pull requests. Details under [Fix and upstream](#fix-and-upstream). |
| Workaround | Empty the preload queue after you tighten a disposable template |

## What to do

Run these checks where each comment says. They only read:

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

After you tighten a disposable template, follow [WORKAROUNDS.md, section 10][wa10], which was verified live: it empties the preload queue with the dom0-wide setting. A disposable that is already in use keeps the rules it was created with, by design, before and after the fix, so also close the running disposables of that template.

For DNS after a change of DNS servers, use the steps in [WORKAROUNDS.md, section 18](../WORKAROUNDS.md#18-post-saturation-self-checks-december-2026) in the net qube or VPN qube. They were verified in network namespaces only, not on a live Qubes system. Don't add `down` or `dns-change` to `qubes-nmhook` (see [Corrections](#retracted-and-dropped-candidates)).

For the IPv6-off rules, no action is recommended. Loading the IPv6-off file by hand would also block IPv6 inside a qube's own VPN tunnel.

On Whonix, keep the `security-misc` defaults that the last check above shows, and enable only the `onion-grater` example profiles you need.

After updating, check these:

- Preloaded disposables: the verification loop in [WORKAROUNDS.md, section 10][wa10] shows the same firewall rules for every waiting disposable as for its template.
- A qube with IPv6 off: `sudo nft list tables` shows `table ip6 qbs-filter`, and `sudo nft list table ip6 qubes` shows only the empty `custom-input` and `custom-forward` chains.
- DNS: after a DNS change, the `conntrack` listing above shows no flow whose reply comes from the old resolver.

## 1. Preloaded disposables can keep an old firewall or old tags

With preloading on, Qubes starts a disposable from your disposable template (for example `default-dvm`) before you ask for one, copying the template's firewall rules and tags at that moment. If you then tighten the template, for example with "Limit outgoing connections" in Qube Settings, the waiting disposable keeps the old rules in `sys-firewall`. The next file you open in a disposable goes to that disposable, with the old network access.

### Who has preloading on

On fresh R4.3 installs with about 15 GB of RAM or more, the installer pre-selects "Preload disposable qubes". The Salt state then sets `preload-dispvm-max` to 1, or to 2 from 32 GB. The final review read this from the installer and Salt sources, and the other review also reports `preload-dispvm-max = 1` as the 4.3.2 default. The lab's own first-boot journal (3 December 2026, 24 GB of RAM) shows Initial Setup in dom0 setting `preload-dispvm-max` from none to 1 and the threshold to 1500, with its default choices. That first boot failed before it set the global `default_dispvm`, so the whole default chain wasn't seen live.

In-place upgrades from 4.2 with `qubes-dist-upgrade` turn preloading on too, at stage 5, on machines with at least 15000 MiB. That was read from the script, not run. Check your system with `qvm-features dom0 preload-dispvm-max`.

### What is new and what isn't

This is the same bug as the earlier preloaded-disposable item in [Advisory 01](01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md), shown live in [Trace 09](../../traces/09-live-preloaded-disposables-keep-old-firewall.txt). It was fixed first by commit 2/4 of the earlier [`qubes-core-admin.patch`](../../patches/qubes-core-admin.patch), which the commit described here supersedes.

Upstream already handled the same kind of lag for the stronger `netvm` setting as an ordinary update. Stock `qubes-core-dom0` 4.3.53 discards waiting preloads when the `netvm` of the template changes. That was the upstream fix for `QubesOS/qubes-issues#10525`, shipped in 4.3.40 without a bulletin. This finding is the part that fix left out: firewall rules and tags.

The fix replaces stale preloads as soon as the template's firewall or tags change, not only when one is requested. It also discards a preloaded disposable once one of its temporary (`expire=`) rules expires. The rule expires on the template and the preload at the same time. But a preload that was running during the temporary `accept` window already had full network access while it booted and idled, and could hold open connections. Without that check, `[] == []` treated it as clean.

Use this commit only together with this audit's `11319` fix. With the `11319` fix alone, the temporary rule already stops working on a waiting preload at the deadline: a paused preload counts as running, and `sys-firewall` reloads its rules. In a unit run by the final review (not live), stock 4.3.53 with this commit alone judged every newly preloaded disposable outdated after a temporary rule on the template had expired. Preloading then stopped working for that template until its rules were saved again.

### Wrong policy tags on disposables whose template has a non-default audio or GUI qube

A separate upstream bug in `qubes/ext/audio.py` and `qubes/ext/gui.py` gives some disposables wrong protected policy tags. A new disposable gets the default tags first, `audiovm-dom0` and `guivm-dom0` or the system default, and copies its template's settings afterwards. Neither extension updates the tags when the settings are copied. So a disposable whose template uses `audiovm=None`, `audiovm=sys-audio`, `guivm=None` or `guivm=sys-gui` starts with the wrong tags, whether it is preloaded or started on demand. Qrexec and Admin API policy rules that match `@tag:audiovm-*` or `@tag:guivm-*` then match it wrongly. With default audio and GUI settings the tags are right.

The microphone isn't affected: `qubesguidaemon/mic.py` checks the `audiovm` property rather than the tag, so a disposable with `audiovm=None` doesn't gain dom0 microphone attachment. In the first draft of the preload fix, this bug made every preload of such templates, or of templates with `tag-created-vm-with`, look outdated and get discarded. The fix syncs the `audiovm-*` and `guivm-*` tags when the properties are cloned, and compares against a snapshot of the template's tags taken when the disposable was created.

<details>
<summary>The code path behind the wrong tags</summary>

`QubesVM.__init__()` fires `domain-init`, which stamps the default `audiovm-dom0` and `guivm-dom0` tags, or the system-default `audiovm-*` and `guivm-*` tags. That happens before `DispVM.__init__()` runs `clone_properties(template)`, and neither extension handles `clone-properties`. The tag sync on `clone-properties` came from the first review, and the snapshot of the template's tags from the final review.

</details>

### How it was shown

The base bug was shown live in [Trace 09](../../traces/09-live-preloaded-disposables-keep-old-firewall.txt). Commit 1 of the final fix ran live before and after on stock `qubes-core-dom0-4.3.53` in [Trace 41][t41]. For both the tightening case and the expiry case, 2 of 2 echo requests left `sys-net` before the fix and 0 after it. The wrong `audiovm-dom0` tag was present before and absent after.

To fit stock 4.3.53, the run left out the `firewall.py` hunk for `_on_expire_timer()`, a function that only the `11319` fix adds. Some other hunks applied with fuzz, and the two-line "qube directory still exists" guard from the `11318` patch was added. The published stack (`11318`, `11319` and commit 1) is unit-tested only. On stock code the expiry leak itself comes from the missing timer on copied rules, the `Firewall.clone()` case of `#11319` (item 4 of [`05-MEDIUM`](../01-in-qubes-threat-model-qsb/05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart.md)).

Trace 41 used a throwaway template with its own `preload-dispvm-max`, not `default-dvm`. All three requests after the fix were cold starts of about 41 to 43 s. So the trace doesn't show that a waiting disposable of an unchanged template is still handed out after the fix. Only unit runs show that. After Trace 41, `rpm -V qubes-core-dom0` reports only the compiled `.pyc` caches of the five swapped modules, because the trace runner deleted them and Python rebuilds them when needed. All 5 `.py` source files match stock 4.3.53 byte for byte.

### Why it stays in this folder

It needs a dom0 settings change, it affects only the 1 or 2 disposables already waiting, and it heals once they are used. No qube can trigger it. Both placement reviews after the live Trace 41 kept it in this folder: it is a self-healing lag after a dom0 change, not a standing default gap that a qube can use at will. The closest official bulletin is [QSB-047](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-047-2019.txt), about disposables with more network access than configured.

## 2. `qubesd`: a cancelled qube start, a double removal, and an import during start

None of these has a demonstrated security impact.

Cancelled start, on the development branch `main` only: killing or shutting down a qube very early in its start could leave it stuck as "Transient". The next start then reported success without creating a domain. This was shown in a simulation with a fake libvirt. The first patch fixed that, but in a narrow window that both reviews found, it could stop the qube's storage while its domain was still alive and report "Halted". Both reviews supplied corrected versions that destroy the new domain before stopping storage and clean up the start waiter. The version of the final review also narrows the catch to `Exception` and `CancelledError`. The last cross-check asked that the start task be cleared on every exit path, and that a failing "start failed" listener can't skip the clean-up. The published `main` commit includes both.

On release 4.3 nothing can cancel a start, as the final review found after checking every cancel call. It recommended leaving these hunks out of the 4.3 patch, which the other review's corrected 4.3 patch had kept, and the published 4.3 series leaves them out. This needs a run on a real system based on `main`.

Double removal: a second concurrent `admin.vm.Remove` got an obscure `KeyError` instead of "qube not found". This is cosmetic.

Volume import while the qube starts: only the legacy `file` storage driver could commit an import over a qube that started meanwhile. LVM, ZFS and `file-reflink` already refuse. The fix re-checks under the start lock.

## <a name="3-the-ipv6-is-off-firewall-rules-are-never-loaded-inside-qubes-already-known-a-one-line-fix-breaks-vpn-set-ups"></a>3. The "IPv6 is off" firewall rules are never loaded inside qubes

This is already known, and a one-line fix breaks VPN setups. `network/qubes-iptables` still compares with the name `ip6tables`, which stopped being used in commit `28b95535` (February 2023). So a qube with IPv6 turned off, the default, loads the normal IPv6 rules instead of the stricter "IPv6 disabled" file.

The effect is small. The same line is fixed by the earlier `qubes-core-agent-linux-firewall-leaks.patch` described in [Advisory 05](05-LOW-qubes-firewall-stop-and-restart-ip-leak.md). In the namespace test, a neighbour on the uplink of the qube got ping replies from the qube's link-local address, and a Router Advertisement gave the qube an IPv6 address and default route. IPv6 forwarding stays off, and the anti-spoofing rules already drop the IPv6 packets of downstream qubes, so no traffic of another qube leaked.

The first one-line fix of this audit, only the first of the three changes of the earlier patch, broke two things users rely on in the namespace tests. One is the IPv6 kill-switch line that five popular forum VPN guides use: `nft add rule ip6 qubes custom-forward …` failed with "No such file or directory". The other is IPv6 inside a VPN tunnel that the qube runs itself.

The fix keeps the earlier three-part patch. It keeps the empty `custom-input` and `custom-forward` chains, and removes the `qbs-filter` table again when IPv6 is turned on later. It also adds `ct state established,related accept` to the IPv6-off input chain. In the test that kept the qube's own tunnel IPv6 working, while pings, Router Advertisements and unsolicited connections stayed blocked. The final review proposed that last line as a maintainer decision. The published patch includes it, and the last cross-check passed it.

## <a name="4-a-netvm-or-vpn-qube-can-keep-sending-one-dns-flow-to-the-old-resolver-after-its-dns-servers-change"></a>4. A net qube or VPN qube can keep sending one DNS flow to the old resolver after its DNS servers change

Qubes forwards DNS from downstream qubes, at addresses `10.139.1.1` and `10.139.1.2`, to the net qube's real DNS servers with a NAT redirect. When the servers change, for example when a VPN connects, `qubes-setup-dnat-to-ns` replaces the redirect rules. But NAT rules apply only to new connections. A client that keeps using the same UDP socket, or an open TCP connection to port 53, keeps reaching the old resolver.

A namespace test forwarded traffic through the real Qubes rules, including the fast-path flow table:

| Check | Before the fix | After the fix |
|---|---|---|
| Client reusing one socket, two queries after the change | both answered by the old resolver | both answered by the new one; the old resolver saw 0 |
| Open TCP/53 connection across the change | keeps talking to the old resolver | reset |
| Established flow after the rules switched to "drop" (no resolver) | still answered | no answer |
| Query from a new socket (what normal resolvers do) | new resolver | new resolver |

The test used `ip netns` with the real Qubes nftables rules and the `qubes-accel` fast path (`[OFFLOAD]`). In it, a downstream client that reuses one UDP/53 socket, such as a forwarding stub or caching daemon, keeps sending DNS queries to the previous upstream DNS server. So does an open TCP/53 stream. Both bypass the updated resolver setting and the `dnat-dns` `drop` rule until conntrack is flushed. Standard stub resolvers open a new UDP socket per query and switch at once. A live leak to an ISP resolver across a full-tunnel VPN connection wasn't demonstrated.

The fix deletes the connection-tracking entries for UDP and TCP port 53 to the two Qubes DNS addresses after it replaces the rules. It also keeps the exit status of `nft` on failure. That was a correction by the final review, because the first version printed a Python traceback. `conntrack` is already a package dependency.

## <a name="5-whonix-hardening-non-default-modes-and-example-profiles"></a>5. Whonix hardening in non-default modes and example profiles

### `onion-grater`

`onion-grater` filters what Whonix-Workstation software may say to Tor.

Four opt-in profiles allow `HS_DESC` events: `40_bisq`, `40_cwtch`, `40_haveno` and `40_onionshare`. When one of them is enabled on a shared `sys-whonix`, a compromised workstation receives, in real time through `650 HS_DESC` events, the unredacted `.onion` addresses that other workstations host or visit. [Advisory 34](34-MEDIUM-whonix-onion-grater-bisq-sdwdate-and-qubes-whonix.md) has the fix for `40_bisq`, and commit 4/4 here adds `own-onions-only: true` to the other three profiles.

The review of 5 and 6 December tested this only against a fake Tor. On 16 December 2026 the leak was shown live on bare-metal Qubes OS 4.3.2, with a Whonix-Gateway 18 qube serving two Whonix-Workstation 18 qubes over real Tor. With `40_bisq`, workstation A received 16 `UPLOAD` and 16 `UPLOADED` events about the new onion service of workstation B, plus the `RECEIVED` and `FAILED` events of the two lookups of B. With `40_onionshare` it received 2 `CREATED`, 16 `UPLOAD` and 16 `UPLOADED` events. With the fix proposed upstream in `onion-grater#16`, A got none of these, and B still got every event it needs ([proof](../../proofs/Whonix__onion-grater__16/qubes-whonix/README.md)).

Some protocol checks were tested against the real `tor 0.4.9.15`:

- A NUL byte (`\x00`) truncates an appended `Flags=DiscardPK` in `40_wahay.yml`, and Tor returns `250-PrivateKey=...` for the service the client itself just created. That breaks the `DiscardPK` containment, but no other workstation's keys are exposed. `40_bitcoind.yml` places `(\S+)` before `Port=8333`, so Tor rejects the same trick there.
- Tor accepts a bare `\r` as whitespace in commands and arguments (`GETINFO\rversion` succeeds). That allows regex smuggling where the filter is whitespace-sensitive, and framing or log confusion in `stem`. It isn't multi-command injection, because Tor splits commands on `\n`.
- `GETINFO circuit-status` queries with a trailing space or several keys bypass the `arg_str == "circuit-status"` check of `tor-browser-mode`. On real Tor they return unfiltered circuits of other clients if a custom profile enables `tor-browser-mode`, but no shipped profile does. Uppercase is rejected by real Tor.

The patch also stops non-ASCII bytes from crashing the client's own session, and fixes how `confs` patterns are built. The filter test suite ran against a fake Tor. These commits depend on the earlier frontier `onion-grater` patch and fail at run time when applied alone.

### `whonix-firewall`

In Whonix's non-default `timesync-fail-closed` mode, all Tor access except for `sdwdate` is supposed to stay blocked until the clock is synced. Any unprivileged local user (`UID 1000`) on `sys-whonix`, or on a workstation, could bypass that block over the loopback interface. Ports that stayed open:

- `127.0.0.1:9108`, the SOCKS port of `sdwdate`, which was open to all UIDs and fail-open if `SDWDATE_USER` is empty;
- Tor's `HTTPTunnelPort` and `SocksPort` range `9152-9229`, `TransPort` `9040` and `9041`, and `DNSPort` `5300` and `5400`;
- the gateway's own interface addresses (`10.152.152.10:9050`, `[fd19:c33d:88bc::10]:9050`, `127.0.0.2:9108`), which route through `oifname "lo"` and bypassed the `127.0.0.1` and `::1` checks.

This was verified in Linux network namespaces: `OPEN` before and `BLOCKED` after for `UID 1000`, with `OPEN` kept for `sdwdate` (`UID 104`). The published patch matches on `oifname "lo"`, closes port 9108 if `SDWDATE_USER` is empty or missing, and replaces `ip6 nexthdr` with `meta l4proto`, where no bypass was shown. It also blocks ICMPv6 Router Advertisements and redirects on the internal interface, as defence in depth: real Whonix already sets `accept_ra=0` and `accept_redirects=0` through `security-misc`. Both reviews corrected the patch so that upstream's dry-run test passes.

## Fix and upstream

The patches are in [`patches/verified/post-saturation/p6-qubesd-net-whonix/`](../../patches/verified/post-saturation/p6-qubesd-net-whonix/). `qubes-core-admin` has 4 commits on `main` and 3 on `release4.3`, with no start-cancel commit there. `qubes-core-agent-linux` has 2 commits per branch and no `qubes-nmhook` change. `whonix-firewall` has 3 commits and `onion-grater` has 4. The published files include the changes the last cross-check asked for (round 2 PASS, [review record](../../verification/verified-patches/post-saturation/reviews/cross-signoff-rounds-1-2-3.md)). Older second-pass commits for the same repositories that don't overlap are in [`pass2-unified/`](../../patches/verified/post-saturation/pass2-unified/README.md).

| Item | Upstream, as of 17 December 2026 |
|---|---|
| Preloaded disposables | Issue [#11372][i11372] (labelled `P: default`) and pull request [`qubes-core-admin#1015`][pr1015]. ben-grande reviewed the pull request on 16 December ("Looks alright."). Not merged. |
| IPv6-off rules | Issue [#11375][i11375] and pull request [`qubes-core-agent-linux#710`][pr710], both open, no maintainer comment |
| DNS after a server change | Issue [#11376][i11376] and pull request [`qubes-core-agent-linux#711`][pr711], both open, no maintainer comment |
| `onion-grater` profiles | The cross-workstation leak of the opt-in profiles is issue [`Whonix/onion-grater#15`][og15], tagged `[sec:mid]` by this audit, with pull request [`#16`][og16]. Both open, no maintainer comment. |

Related earlier work: [Advisory 01](01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md), [Advisory 05](05-LOW-qubes-firewall-stop-and-restart-ip-leak.md) and [Advisory 44](44-LOW-whonix-workstation-ipv6-firewall-tirdad-syncookies-replace-ips-and-key-perms.md).

## What wasn't tested live

Apart from [Trace 41][t41] for preloaded disposables and the `onion-grater` leak on bare-metal Qubes-Whonix 18 ([proof](../../proofs/Whonix__onion-grater__16/qubes-whonix/README.md)), nothing new on this page ran on a live Qubes system. The namespace tests used kernel 7.0 and veth pairs, not a Qubes kernel or a Qubes VM, though with real `nft`, `conntrack` and the real Qubes scripts and rule files. NetworkManager and WireGuard were replaced by calling the hook by hand. The `onion-grater` proxy test suite ran against a fake Tor. Only the wire parsing of the NUL byte in `DiscardPK`, the bare `\r` and `GETINFO circuit-status` was also checked against real `tor 0.4.9.15` in a container. The `qubesd` start fixes for `main` come from a simulation with a fake libvirt. Package freshness of the live Qubes OS 4.3.2 lab wasn't checked by this audit or its reviewers.

## Corrections

An earlier version of this page said "Systems upgraded from 4.2 do not get it automatically" about preloading. That is wrong, as the final placement review of 6 December 2026 found: `qubes-dist-upgrade` turns preloading on at stage 5 on machines with at least 15000 MiB.

<a name="retracted-and-dropped-candidates"></a>Three candidates were refuted or dropped:

- The `devices_denied` "bypass" is refuted. The audit reported that an Admin API caller can attach a device on a qube's deny list by asking for a non-manual attach mode. That is intended behaviour. It was point 2 of `QubesOS/qubes-issues#11323`, which the maintainer closed as *"very much intentional. `devices_denied` is supposed to protect against accidental manual attach to a wrong qube"*. The earlier pass already recorded it in [`patches/WITHDRAWN.md`](../../patches/WITHDRAWN.md) and explained it in the retracted [Advisory 19](../retracted/RETRACTED-19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md). The proposed patch also broke `qvm-device <class> attach --persistent`: on 4.3 the device was silently not attached, and on `main` the tool died with `ProtocolError`.
- Making `qubes-nmhook` react to `down`, `reapply` and `dns-change` was dropped because it created a DNS leak. The final review replayed it in network namespaces. After a NetworkManager WireGuard tunnel went down, the resolver of the ISP answered a DNS query of an application with the change, and 1 query reached it. Without the change the query got no answer, and 0 queries reached it. The same change had already been withdrawn once from the earlier firewall patch for this reason.
- The IPv6 brackets for `anon-ws-disable-stacked-tor` are refuted. The real `systemd-socket-proxyd` (systemd 255) splits `host:port` at the last colon and passes the host to `getaddrinfo()` unchanged. The existing unbracketed form `fd19:c33d:88bc::10:9050` works, and the proposed `[fd19:c33d:88bc::10]:9050` fails with "Name or service not known".

## Code execution

A separate check asked whether any of these bugs can execute attacker code or control the instruction pointer (`RIP`). None can, before or after the fixes. The `qubesd`, disposable and firewall items are Python logic and tag or XML state, the firewall rules only reach virtual `nf_tables` registers, and the Whonix C code has no dynamic indirect calls.

<details>
<summary>Details of the code-execution check and how to reproduce it</summary>

`qubesd` and disposables: `py_ast_boundary_check.py` across all 14 primary modules (`11,532` LOC) and 16 companion modules (`12,300` LOC) found `0` `ctypes` pointer writes, `0` `eval`, `exec` or `compile`, `0` `pickle` or `marshal`, and `0` guest-interpolated `shell=True` calls. [Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) (`M10`, `M11`) confirms that Jinja2 `autoescape=True` resists template injection, that `lxml` rejects external entities (`XXE`), and that `appicons_create` rejects `.bashrc` and `/proc/self/mem` symlinks. `13/13` adversarial `pytest` suites pass with `0` command executions and `PC_CONTROLLED = 0` before and after. Verdict class A2.

Firewall, `conntrack`, IPv6 RDNSS and VPN kill switch: these bugs can let unwanted packets through when unpatched, but they never execute attacker code. `py_ast_boundary_check.py --assert-clean` on `qubesagent/firewall.py` and `qubes-setup-dnat-to-ns` found `0` `ctypes`, `eval` or `exec` and `0` `shell=True` calls; `nft` receives rules only over `stdin` with `shell=False`, and `conntrack` receives discrete argument arrays. `nft --debug=netlink -c` in an isolated namespace, checked against `nft_do_chain()` of Linux 6.18, shows that all emitted rules write only to the virtual registers `NFT_REG_VERDICT` and `NFT_REG_1..4`, with bounded `NF_ACCEPT`, `NF_DROP` and `NFT_JUMP` verdicts. `43/43` tests pass with `0` shell executions and `PC_CONTROLLED = 0`. Verdict class A2.

Whonix and Kicksecure (`onion-grater`, `sdwdate`, `whonix-firewall`, `tirdad`, `replace-ips`, `qubes-core-admin-addon-whonix`): `elf_cfg_check.py --assert-zero-indirect-calls` on the Kbuild and userspace `tirdad.o` and on `sclockadj.o` found `0` dynamic indirect calls and `0` indirect jumps. `livepatch` redirects through `ftrace` `RET` to immutable `.text`, matching the booted Clang kCFI `6.18.65` check. `py_ast_boundary_check.py --assert-clean` across all 21 upstream Whonix Python files found `100%` `yaml.safe_load` and `0` `eval`, `exec` or `shell=True`. Proof 17d (`M10`, `M11`) also shows a `ConstructorError` for `!!python/object/apply`, and that `replace-ips` rejects `.bashrc` and `/proc/self/mem` symlinks and FIFOs with `O_DIRECTORY | O_NOFOLLOW` and `O_NONBLOCK`. `PC_CONTROLLED = 0` and `0` command executions before and after. Verdict classes A1 and A2.

The records: the proofs for [`qubesd` and disposables](../../verification/pc-control-proofs/proofs/lane-13-core-admin-restore-dispvm.md) ([JSON](../../verification/pc-control-proofs/verdicts/lane-13-core-admin-restore-dispvm.json)), for [the firewall and VPN rules](../../verification/pc-control-proofs/proofs/lane-14-firewall-nft-vpn.md) ([JSON](../../verification/pc-control-proofs/verdicts/lane-14-firewall-nft-vpn.json)) and for [Whonix and Kicksecure](../../verification/pc-control-proofs/proofs/lane-16-whonix-kicksecure.md) ([JSON](../../verification/pc-control-proofs/verdicts/lane-16-whonix-kicksecure.json)), the [matrix of all such proofs](../../verification/pc-control-proofs/README.md) (`M1` to `M12`), and the verbatim run in [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt). To reproduce from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/tests/run_test.py
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-14-firewall-nft-vpn/tests/run_test.py
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-16-whonix-kicksecure/tests/run_test.py
```

</details>

<details>
<summary>Review records</summary>

`anthropic/claude-fable-5-2` and `google/gemini-4-carbon` both completed their reviews. They refuted two findings, removed half of a third, and found regressions in several first patches. A last `gemini-4-carbon` cross-check of Fable's proposed corrections passed the IPv6-off and DNS ones and asked for more work on the preload, `start()`, `onion-grater` and `whonix-firewall` ones. That work went into the published files, and round 2 passed. The [ledger](../../verification/verified-patches/post-saturation/README.md) lists every step.

Both placement reviews after the live Trace 41 voted to keep the preloaded-disposable item in folder `02`: [`claude-fable-5-2`](../../verification/verified-patches/post-saturation/reviews/fable-5-2-p6-2-preload-placement-review.md) and [`gemini-4-carbon`](../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p6-2-preload-placement-review.md). On this page, "the final review" is the Fable review and "the other review" or "the first review" is the Gemini one.

The review files use these IDs: `P6-1` `devices_denied` (dropped), `P6-2` preloaded disposables (the earlier tracker item `XSW-06`), `P6-3` `qubesd` start, remove and import, `P6-4` IPv6-off rules, `P6-5` DNS conntrack (its `qubes-nmhook` half dropped), `P6-6` `onion-grater`, `P6-7` `whonix-firewall`, and `P6-8` IPv6 brackets (dropped).

</details>

[i11372]: https://github.com/QubesOS/qubes-issues/issues/11372
[i11375]: https://github.com/QubesOS/qubes-issues/issues/11375
[i11376]: https://github.com/QubesOS/qubes-issues/issues/11376
[pr710]: https://github.com/QubesOS/qubes-core-agent-linux/pull/710
[pr711]: https://github.com/QubesOS/qubes-core-agent-linux/pull/711
[og15]: https://github.com/Whonix/onion-grater/issues/15
[og16]: https://github.com/Whonix/onion-grater/pull/16
[pr1015]: https://github.com/QubesOS/qubes-core-admin/pull/1015
[wa10]: ../WORKAROUNDS.md#10-preloaded-disposables-keeping-old-firewall-and-qubesstartapp-long-app-ids
[t41]: ../../traces/41-live-preload-dispvm-p602-firewall-expire-and-tags-pre-and-post.txt

Models used: finding and patches not recorded, patch and placement review by Claude Fable 5.2 and Gemini 4 Carbon, text by Claude Opus 5.5.
