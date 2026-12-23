# Upstream Commit Security & Regression Delta Review (2026-12-23)

- **Reviewed ranges (isolated scratch clones under `<lanes>/UPSTREAM-DELTA-20261223-NEON/work/`):**
  - `QubesOS/qubes-gui-daemon`: `cd07eadd03..04fa479dd3` (`main`, 1 PR: `#192`; `release4.3` unchanged at `89e98a401e`)
  - `QubesOS/qubes-core-agent-linux`: `8966e19c..b7b82087aa` (`main`, 5 PRs: `#713`, `#698`, `#694`, `#704`, `#710`; `release4.3` unchanged at `e1cf5585c0`)
  - `QubesOS/qubes-core-admin`: `f4313e56..8e45f31d19` (`main`, 2 commits: `617836b9d1`, `8e45f31d19`; `release4.3` unchanged at `d092db8bd9`)
- **Read-only tree verification:** `<lanes>/qubeswave/trees/{r44,r43}/*` verified unmodified (`git status --porcelain` clean on all 6 trees).
- **Summary:** 3 verified leads found, all in `QubesOS/qubes-core-agent-linux` `PR #694` (`qubes-rpc/resize-rootfs`): 2 conditional functional regressions (dm-backed/read-only root and MBR bootable `*` partition infinite hang) and 1 intra-VM hardening/LPE bug (`PATH="/run/qubes:$PATH"` in `0775 root:qubes` `/run/qubes`, outside Qubes' cross-VM threat model). **0** cross-VM QSB-grade security issues. **0** unsolicited public comments recommended (policy: no unsolicited comments unless a verified cross-VM security issue or confirmed default-user regression; keep `PR #694` items internal unless confirmed live on standard Qubes configs).

---

## 1. `QubesOS/qubes-gui-daemon` (`cd07eadd03..04fa479dd3`)

### `PR #192` — `c6a44d281d` (`besendorf`: `icon-receiver: retry cached icons when windows become discoverable`, merged by `04fa479dd3`)

**Files changed:** `window-icon-updater/icon-receiver` (+38 / -37).

**Line-by-line review:**
- `icon-receiver:108-115` (`__init__`): Adds `xproto.EventMask.PropertyChange` alongside `SubstructureNotify` on `self.root` so `icon-receiver` receives `_NET_CLIENT_LIST` updates. When `self.icon_cache` is empty (normal steady state), non-`DestroyNotifyEvent` events exit immediately at `elif self.icon_cache and ...` (`:276`), so overhead on root property changes (`_NET_ACTIVE_WINDOW`, etc.) is negligible.
- `icon-receiver:123-125, 338-343` (`self.icon_cache`, `cache_icon`): Converts `self.icon_cache` from a 5-element newest-first list of `(winid, icon_data)` tuples to an insertion-ordered `dict` (oldest-first, bounded to 5 entries via `pop` + re-insert + `del self.icon_cache[next(iter(self.icon_cache))]`). Logic is clean and exact on Python 3.7+.
- `icon-receiver:269-291` (`handle_pending_events`):
  - `DestroyNotifyEvent` simplifies `.pop(remote_id)` to `.pop(remote_id, None)`.
  - Retry branch now triggers on `CreateNotifyEvent`, `MapNotifyEvent`, or root `PropertyNotifyEvent` for `_NET_CLIENT_LIST`, **only when `self.icon_cache` is non-empty**. Crucially, it calls `self.refresh_windows_mapping()` directly and looks up `self.remote2local_window_map.get(remote_winid)` instead of calling `self.search_for_window(remote_winid)`. Iterates over `list(self.icon_cache.items())`, so `del self.icon_cache[remote_winid]` during iteration is safe.
- `icon-receiver:389-395` (`handle_client`): Moves `set_icon_for_window` to `else:` and calls `self.icon_cache.pop(remote_winid, None)` so a newer live icon drops any superseded cached entry.

**Security / regression verdict:**
- **No new security bug or user-impact regression.**
- **Minor code-note (internal only, no public comment):** `refresh_windows_mapping()` is still invoked inside the `for ev in iter(self.conn.poll_for_event, None):` loop once per matching event rather than coalesced once after draining the pending event batch, and `self.icon_cache` remains a single global 5-slot dict shared across all qubes.

**Impact on pinned wave leads:**
- **`Q43-D-0011-04` (partially fixed on `main`; unchanged on `release4.3`):**
  - The mutual recursion `handle_pending_events -> search_for_window -> handle_pending_events` (`RecursionError`) is **fixed on `main`** because `handle_pending_events` no longer calls `search_for_window`.
  - Per-event scan amplification drops from 5x `refresh_windows_mapping()` per `CreateNotifyEvent` to 1x per `{CreateNotify, MapNotify, root _NET_CLIENT_LIST PropertyNotify}` when `icon_cache` is non-empty (still uncoalesced across a burst).
  - Global 5-slot cross-qube cache eviction (and up to `5 * 16 MiB` pinned in `icon_cache`) **remains unchanged**.
- **`Q44-G-0022-02` (unfixed on both `main` and `release4.3`):**
  - `watch_window()` (`:160-165`) still discards the `ChangeWindowAttributesChecked` `VoidCookie` without `.check()` or `discard_reply()`.
  - `set_icon_for_window()` (`:327-336`) still issues unchecked `ChangeProperty` (`is_checked=False`), routing `BadWindow` into the X11 event queue.
  - `handle_pending_events()` (`:269-291`) still calls `self.conn.poll_for_event` with no `try/except xcb.XError`. (Minor behavioral shift: because `handle_pending_events` no longer drains later `DestroyNotifyEvent`s recursively before retrying cached icons, a `DestroyNotifyEvent` queued behind a `CreateNotify`/`MapNotify`/`_NET_CLIENT_LIST` event for a window already placed in `remote2local_window_map` by an intervening `search_for_window` is not processed before `set_icon_for_window` runs, slightly widening the stale-window trigger window.)

---

## 2. `QubesOS/qubes-core-agent-linux` (`8966e19c..b7b82087aa`)

> **PR-number note:** The task prompt listed `09efac9854` as `PR #713`. In upstream git history, merge `805f07e8` is `PR #713` (`319859fa`: `remove yum support`), and merge `5420d540` is `PR #698` (`09efac9854`: `firewall: skip link-local IPv6 nameservers`). Both are reviewed below.

### 2a. `PR #713` — `319859fa` (Yanase Yuki: `remove yum support`, merged by `805f07e8`)
- **Files changed:** `network/update-proxy-configs`, `package-managers/Makefile`, `package-managers/yum-qubes-hooks.{conf,py}` (deleted), `rpm_spec/core-agent.spec.in`.
- **Review:** Clean removal of obsolete Python 2 `yum` hooks and `/etc/yum.conf.d/qubes-proxy.conf` handling while preserving `/etc/yum.repos.d/qubes-r4.repo` (used by `dnf`). Verified no remaining callers of `install-yum` or `yum-qubes-hooks` across `b7b82087aa`. `%post` safely removes leftover `/etc/yum.conf.d/qubes-proxy.conf` if present.
- **Verdict:** Clean; **0** security or regression issues.

### 2b. `PR #698` — `09efac9854` (`hippalectryon-0`: `firewall: skip link-local IPv6 nameservers`, merged by `5420d540`)
- **Files changed:** `qubesagent/firewall.py` (`FirewallWorker.dns_addresses`), `qubesagent/test_firewall.py`.
- **Review:** Replaces brittle `line.startswith('nameserver')` / `line.split(' ')[1]` parsing with `tokens = line.split()`, `tokens[0] == 'nameserver'`, `ipaddress.ip_address(tokens[1].split('%')[0])`, skipping `addr.version == 6 and addr.is_link_local` (`fe80::/10`), and yielding canonical `str(addr)` when `family in (None, addr.version)`.
- **Edge cases checked:**
  - Zone IDs (`fe80::1%wls6`, `2001:db8::1%eth0`): `.split('%')[0]` strips `%zone` before `ip_address()`, which is necessary on Python 3.9+ because `IPv6Address('fe80::1%wls6')` otherwise succeeds and preserves `%wls6` in `str(addr)`.
  - Inline comments (`nameserver 1.1.1.1 # comment` -> works; `nameserver 1.1.1.1#comment` -> `ValueError`, safely skipped instead of breaking `nft`).
  - Canonicalization side benefit: `yield str(addr)` outputs RFC 5952 lowercase compressed IPv6, eliminating non-canonical IPv6 string mismatches against `conntrack -L` in `is_blocked()` (part of `Q44-G-0159-03` sub-defect 6).
  - Minor pre-existing note (not introduced here): duplicate `nameserver` lines in `/etc/resolv.conf` are not deduplicated in `dns_addresses()`, and loopback stubs (`127.0.0.53`, `::1`) are still yielded as before.
- **Verdict:** Clean fix; **0** security or regression issues.

### 2c. `PR #694` — `4f8df345a7..5f0fcdbf48` (`crass` / Glenn Washburn: `resize-rootfs` direct invocation + conditional partition resize + udev settle hook + XFS/BTRFS support, merged by `9f5c31d6`)
- **Files changed:** `qubes-rpc/resize-rootfs`, `init/resize-rootfs-if-needed.sh` (deleted), `vm-systemd/qubes-rootfs-resize.service`, `vm-init.d/qubes-core-early`, `debian/qubes-core-agent.install`, `rpm_spec/core-agent.spec.in`.

**Verified issues found (3 leads — all conditional/non-default or intra-VM; 0 QSB cross-VM breaks):**

1. **[REGRESSION — Conditional: dm-backed / read-only root volumes] `DEV=${DEV%%[0-9]}` truncates `/dev/dm-0` to `/dev/dm-` and fails `blockdev --getro` (`qubes-rpc/resize-rootfs:5-13`).**
   - Code:
     ```sh
     ROOTDEV=/dev/mapper/dmroot
     DEV=$(readlink -e "$ROOTDEV")
     DEV=${DEV%%[0-9]}
     if [ "$(blockdev --getro "$DEV")" -eq "1" ]; then
     ```
   - Mechanism (verified in `/bin/sh`, `/bin/dash`, `/bin/bash`): When a VM boots with a read-only root volume (`ro=1`, e.g., `qvm-volume config <vm>:root rw False` or custom dm-backed root), `qubes-linux-utils/dracut/full-dmroot/qubes_cow_setup.sh:110-112` creates a device-mapper snapshot `dmroot`, which udev exposes as `/dev/mapper/dmroot -> ../dm-0`. `readlink -e` returns `/dev/dm-0`, `DEV=${DEV%%[0-9]}` strips the trailing digit to `/dev/dm-` (and turns `/dev/dm-10` into `/dev/dm-1`, `/dev/xvda10` into `/dev/xvda1`, `/dev/nvme0n1p3` into `/dev/nvme0n1p`), and `blockdev --getro "/dev/dm-"` fails with `ENOENT` under `set -e` before `case "$(stat -Lc %t:%T "$ROOTDEV")"` ever reaches its `$dm_major:*)` branch (`:66-76`).
   - User impact: Previously `resize-rootfs-if-needed.sh` checked `blockdev --getro /dev/xvda` and exited `0` cleanly when `xvda` was read-only; now `qubes-rootfs-resize.service` fails on boot and `qubes.ResizeDisk` fails on any VM whose `/dev/mapper/dmroot` symlinks to `/dev/dm-N`. Does **not** hit default `lvm_thin`/`file-reflink` AppVMs/Templates (where `AppVM.default_volume_config['root']['rw']` is `True` and `/dev/mapper/dmroot -> ../xvda3`).

2. **[REGRESSION — Conditional: DOS/MBR root disk with a bootable `*` partition flag, or failed kernel resize] `verify_partitions_synced` reads `End` instead of `Sectors` inside an unbounded `while` loop (`qubes-rpc/resize-rootfs:15-22, 32, 54-56`).**
   - Code:
     ```sh
     verify_partitions_synced() {
         sfdisk -l "$1" |
           grep "^$1" |
           while read -r pdev _ _ sz _; do
             [ "$sz" -eq "$(blockdev --getsz "$pdev")" ] || return 1
           done
     }
     ...
     while ! verify_partitions_synced "$DEV"; do
         sleep 1
     done
     ```
   - Mechanism (verified empirically with real `sfdisk -l` on GPT and MBR images):
     - Standard Qubes GPT templates print `Device Start End Sectors Size Type`, so field 4 (`sz`) is `Sectors` (works, even when `sfdisk -l` warns on stderr about backup GPT mismatch on an enlarged image).
     - DOS/MBR disks with any bootable partition print `Device Boot Start End Sectors Size Id Type` (e.g., `/dev/xvda1 * 2048 22527 20480 10M 83 Linux`). Field 2 is `*`, shifting `Sectors` to field 5, so `sz` captures `End` (`22527`) instead of `Sectors` (`20480`). `[ 22527 -eq 20480 ]` always returns `1`. (Line 32 `read -r _ _ E _ _` similarly reads `Start` if the last partition has `*`.)
     - Because `while ! verify_partitions_synced "$DEV"; do sleep 1; done` has **no retry cap or timeout**, resizing any MBR disk with a bootable flag (or any disk where `partprobe` fails to update kernel partition size) hangs `qubes-rootfs-resize.service` (`Before=local-fs.target`) or `qubes.ResizeDisk` indefinitely.

3. **[HARDENING / INTRA-VM LPE — Outside Qubes cross-VM threat model] Unsafe `PATH="/run/qubes:$PATH" partprobe` and fixed script path `/run/qubes/udevadm` in group-writable `0775 root:qubes` `/run/qubes` (`qubes-rpc/resize-rootfs:51-57`).**
   - Code:
     ```sh
     echo "$(command -v udevadm)" '"$@" $([ "$1" = "settle" ] && echo --timeout=0)' > /run/qubes/udevadm
     chmod +x /run/qubes/udevadm
     PATH="/run/qubes:$PATH" partprobe "$DEV"
     ```
   - Mechanism: `vm-systemd/qubes-sysinit.sh:22-24` creates `/run/qubes` with `chgrp qubes /run/qubes && chmod 0775 /run/qubes` (no sticky bit). Because `qubes-rpc/resize-rootfs` also runs at runtime as `root` via `qubes.ResizeDisk` when dom0 resizes a running VM's root volume, any non-root process in group `qubes` can drop `/run/qubes/partprobe` (resolved and executed directly as `root` via `PATH="/run/qubes:$PATH" partprobe`) or unlink/replace `/run/qubes/udevadm`.
   - Scope: Intra-VM `group qubes -> root` privilege escalation. Outside Qubes' cross-VM threat model (default templates include passwordless sudo), relevant only to hardened VMs that remove `qubes-core-agent-passwordless-root`. Should use `mktemp -d` under `/run` (`0700 root:root`), invoke `partprobe` via absolute path (or keep only the wrapper in a `0700` dir), add `#!/bin/sh`, and clean up via `trap`.

**Minor code-notes in `PR #694` (not standalone regressions):**
- `/run/qubes/udevadm` lacks a `#!/bin/sh` shebang; verified empirically that `/bin/sh -c "udevadm settle"` (matching Debian `partprobe`'s C `system()` call) falls back to `/bin/sh` on `ENOEXEC` and succeeds, while direct `execve` fails with `OSError(8, 'Exec format error')`.
- No `trap` cleanup for `/run/qubes/udevadm` if `partprobe` fails under `set -e`, and concurrent invocations (`qubes.ResizeDisk` racing boot) clobber the fixed path.
- Typo on line 95: `"Resizig not implemented for filesystem type ${fstype}"`.
- Legacy `patches.debian/0001-Revert-Use-sfdisk-instead-of-parted-to-resize-root-p.patch` (Stretch EOL) no longer applies against the rewritten `resize-rootfs`.

### 2d. `PR #704` — `3b450175..bb68edc8` (our merged PR: `firewall` conntrack eviction fixes, merged by `5eec3e38`)
- **Files changed:** `qubesagent/firewall.py`, `qubesagent/test_firewall.py`.
- **Review:** Cleanly fixes integer port-range bounds, portless protocol retention and `--proto <num>` drop for `unknown` protocols, `icmptype` tracking/matching (`--icmp-type`/`--icmpv6-type`), and `icmpv6 -> icmp` rule matching. No regressions introduced.
- **Impact on `Q44-G-0159-03`:**
  - **Fixed on `main` (3 of 6 sub-defects):** (1) string port-range comparison, (2) skipped portless protocols / hardcoded `--dport`, (3) ignored `icmptype` and `icmpv6` mismatch. (And `PR #698` additionally fixes non-canonical IPv6 formatting in `dns_addresses()` from sub-defect 6.)
  - **Still open on `main` (residual `code-note` / `[bug:low]`):** (4) pre-DNAT vs post-DNAT destination mismatch (`conntrack_get_connections` inspects only original-direction `dst=`, not reply-tuple `src=`), (5) missing `con_proto in ('tcp', 'udp')` check on `specialtarget=dns` (niche SCTP/DCCP/UDPLite on port 53), (6) duplicate `dsthost` rules overwriting `ret_dns[host]` in `prepare_rules()`.
  - **Still unfixed on `release4.3` (`e1cf5585`):** All 6 sub-defects remain present until `PR #704` is backported.

### 2e. `PR #710` — `752e18cc..b6348647` (our merged PR: `network: load qubes-ipv6-disabled.nft when IPv6 is off`, merged by `b7b82087aa`)
- **Files changed:** `network/qubes-iptables`, `network/qubes-ipv6-disabled.nft`, `network/qubes-ipv6.nft`, `qubesagent/test_qubes_iptables.py`, `rpm_spec/core-agent.spec.in`.
- **Review:** Fixes `[ "$ipt" = "ip6tables" ]` -> `[ "$ipt" = "ipv6" ]`, keeps `ct state established,related accept` and empty `table ip6 qubes` custom chains in `qubes-ipv6-disabled.nft`, and deletes `table ip6 qbs-filter` when `qubes-ipv6.nft` is loaded. No regressions introduced.
- **Empirical reachability check for `Q44-G-0146-03` (`network/setup-ip` IPv6 `accept_ra=1`, `autoconf=1`, `accept_redirects=1`, NM `[ipv6] method=ignore`):**
  - Boot ordering verified in `vm-systemd/`: `qubes-iptables.service` has `Before=network-pre.target` / `RequiredBy=network-pre.target`, and `qubes-network-uplink@.service` (`setup-ip add eth0`) has `After=network-pre.target` / `Requires=network-pre.target`, so `qubes-iptables` loads before `eth0` comes up.
  - Isolated Linux netns (`unshare -Urn`) verification with real `nft -f` + real `eth0` (`group 1`, `accept_ra=1`) + real ICMPv6 Router Advertisement frames (after `eth0` sends Router Solicitations):
    - **`main` (`b7b82087aa`), IPv6 OFF (default Qubes VM, `qubes-ipv6-disabled.nft` loaded):** All 3 RA frames hit the `table ip6 qbs-filter` `input` drop counter (`counter packets 3 bytes 288`); `ct state established,related accept` does **not** pass RAs; `global addrs on eth0: ''`, `default route on eth0: ''`. **Live reachability is BLOCKED on `main` when IPv6 is OFF** (though `setup-ip` still leaves `accept_ra=1` / `autoconf=1` / `accept_redirects=1` as defense-in-depth debt if nftables is absent/flushed).
    - **`main` (`b7b82087aa`), IPv6 ON (`ipv6` feature enabled -> `/qubes-ip6` or `/qubes-netvm-gateway6` present, `qubes-ipv6.nft` loaded):** `qubes-ipv6.nft` drops `nd-router-advert`/`nd-redirect` only for `iifgroup 2` (downstream `vif+`), while `eth0` (`iifgroup 1`) hits `meta l4proto ipv6-icmp accept`. All 3 RA frames pass through (`drop counter 0`) and install `2001:db8:cafe:0:45c:bdff:fec2:9ac1/64` + `default via fe80::... proto ra`. On non-NM VMs (AppVMs/DispVMs using `configure_network`, where `forwarding=0`), and on NM VMs where `/qubes-netvm-gateway6` exists without `/qubes-ip6` (`method=ignore`), **`Q44-G-0146-03` REMAINS FULLY LIVE-REACHABLE on `main` when IPv6 is ON** (bypassing `qsvc disable-default-route` or in-VM VPNs; note NM VMs with non-empty `$ip6` use `method=manual`, where NM sets `accept_ra=0`, and ProxyVMs with `/qubes-netvm-gateway6` set `net.ipv6.conf.all.forwarding=1` in `network-proxy-setup.sh`, which suppresses Linux RA processing when `accept_ra=1`).
    - **`release4.3` (`e1cf5585`), IPv6 OFF (default) AND IPv6 ON:** `PR #710` is **not** backported to `release4.3`; `qubes-iptables` still compares against `"ip6tables"` and loads `qubes-ipv6.nft` even when IPv6 is OFF. **`Q44-G-0146-03` REMAINS FULLY LIVE-REACHABLE BY DEFAULT on `release4.3`.**

---

## 3. `QubesOS/qubes-core-admin` (`f4313e56..8e45f31d19`)

- **Commits:**
  - `617836b9d1` (`tests: fix rootfs resize test`): updates `TC_05_StandaloneVMMixin` resize target from `20 * 1024**3` to `30 * 1024**3` (and assertion `> 29 * 1024**2` for offline resize; note `test_101_resize_root_img_online` line 1289 still asserts `> 19 * 1024**2`, minor test-only detail).
  - `8e45f31d19` (`tests: try starting AppVM after resizing (but not starting) its template`): adds `TC_06_TemplateVMMixin` integration test in `qubes/tests/integ/basic.py` for `QubesOS/qubes-issues#11211`.
- **Production-code check:** `git diff --name-status f4313e56..8e45f31d19` returns only `M qubes/tests/integ/basic.py`. **Confirmed zero production code touched; 0 security or regression issues.**

---

## 4. Pinned-Wave Lead Status-Impact Table

| Lead ID | Prior Audit Status | `main` Status (Post-Delta) | `release4.3` Status | Exact Delta Impact & Residual Scope |
|---|---|---|---|---|
| `Q43-D-0011-04` | `confirmed-source` `[bug:low]` (`QUBES-CLAIM-AUDIT-B4-ASTRA`, `live-qubes-queue.tsv` P2) | **Partially fixed** (`04fa479dd3` / `PR #192`) | **Unchanged (open)** (`89e98a401e`) | `PR #192` removes `handle_pending_events <-> search_for_window` mutual recursion (`RecursionError` fixed on `main`) and cuts per-event refresh calls from 5x to 1x per `{CreateNotify, MapNotify, _NET_CLIENT_LIST}` (still uncoalesced in-loop). Global 5-slot cross-qube `icon_cache` eviction remains by design. |
| `Q44-G-0022-02` | `code-note` `[bug:low]` (`QUBES-CLAIM-AUDIT-B8-ASTRA`) | **Unchanged (open)** (`04fa479dd3` / `PR #192`) | **Unchanged (open)** (`89e98a401e`) | `PR #192` leaves unchecked `ChangeProperty`, discarded `watch_window` `VoidCookie`, and uncaught `xcb.XError` in `handle_pending_events` untouched; non-recursive handling slightly widens stale-window ordering if a queued `DestroyNotifyEvent` follows a retry trigger. |
| `Q44-G-0146-03` | `reproduced-harness` (`BATCH11`; unassessed/transcription-only in `B11-ASTRA`) | **Mitigated when IPv6 OFF; still live-reachable when IPv6 ON** (`b7b82087aa` / `PR #710`) | **Unchanged — live-reachable by default (IPv6 OFF & ON)** (`e1cf5585c0`) | Verified in netns: `PR #710` (`qubes-ipv6-disabled.nft`) drops all ICMPv6 RAs on `main` when IPv6 is OFF (`ct state established,related` does not pass RAs). `setup-ip` still leaves `accept_ra=1`, `autoconf=1`, `accept_redirects=1` (and NM `method=ignore` when `$ip6` is empty), so `main` with IPv6 ON (non-NM VMs with `forwarding=0`, or NM VMs with `gateway6` and no `ip6`) and all `release4.3` VMs remain live-reachable. |
| `Q44-G-0159-03` | `code-note` `[bug:low]` (`QUBES-CLAIM-AUDIT-B6-ASTRA`) | **Core 3/6 sub-defects fixed; 3 residual sub-defects open** (`5eec3e38` / `PR #704` + `5420d540` / `PR #698`) | **Unchanged (all 6 sub-defects open)** (`e1cf5585c0`) | `PR #704` fixes (1) string port-range comparison, (2) portless protocol skip / hardcoded `--dport`, and (3) ignored `icmptype` + `icmpv6` mismatch; `PR #698` fixes non-canonical IPv6 in `dns_addresses()`. Still open on `main` (`code-note` `[bug:low]`): (4) pre-DNAT vs post-DNAT destination mismatch, (5) missing `tcp/udp` check on `specialtarget=dns`, and (6) duplicate-`dsthost` overwrite in `prepare_rules()`. |
