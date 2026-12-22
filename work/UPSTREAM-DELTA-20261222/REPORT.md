# UPSTREAM-DELTA-20261222: Upstream Delta Security and Regression Audit

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication 2026-12-22T19:33Z

## Baseline and Scope

- Cutoff: `2026-12-21T10:30:00Z` (baseline snapshot `/srv/qubes-lab/runs/completion-20261212/UPSTREAM-DELTA/20261221T1030Z/delta.tsv`).
- Refresh run on `aws` (`boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`): `/srv/qubes-lab/scripts/refresh_repos.sh` exited cleanly with `REFRESH-DONE repos=259 changed=0 failed=0 out=/srv/qubes-lab/runs/completion-20261212/UPSTREAM-DELTA/20261222T1933Z` (see `logs/refresh_repos.log`, `logs/refresh_delta.tsv`).
- Restored repo-set note: 4 clones listed in `20261221T1030Z/delta.tsv` (`desktop-config-dist`, `grub-upstream`, `icon-pack-dist`, `linux-next`) are not present in the restored 259-repo `/srv/qubes-lab/repos/` directory.
- Enumeration method (three-way, saved in `logs/commits_enum.json`):
  1. First-parent walk back past `2026-12-21T10:30:00Z` on each repo's default branch (`base..tip` with `--topo-order`, capturing all earlier-authored merge-commit parents).
  2. Direct SHA diff against `20261221T1030Z/delta.tsv` (additionally caught `qubes-core-admin` `1e951cc989bf` and `qubes-video-companion` `f2c6a08253ba`).
  3. All remote branches (`refs/remotes/origin/*`) since cutoff (caught 2 non-default-branch commits in `qubes-doc`).
- Activity summary: **7 of 259 repositories** had new commits since `2026-12-21T10:30:00Z`, totaling **47 commits** (45 default-branch commits across 7 repos + 2 non-default-branch commits in `qubes-doc`).
- Verification host: throwaway scratch archives on `aws2` (`boot_id` `e8ad5338-df7d-4ce8-b79d-67546ebeb636`) inside containers `localhost/oqu-f41-coredom0-test:latest` and `localhost/t2zc-guest-build:f44`. `/srv/qubes-lab/repos/` on `aws` was never modified (`git status --porcelain` verified clean on all 7 active repos).
- Output policy: **Tracker-only internal audit.** Nothing was posted on GitHub or Matrix, nothing was pushed, and no `JUDGE-QUEUE` items were created. Per standing rules, any lead considered for upstream reporting must go to an independent Claude verification lane first.

## Headline Verdict

- **Security leads (`1`, low-likelihood / high-precondition on Xen):**
  - **S1 (`qubes-core-admin`, PR `#859`, `b49ff438b1c6` + `1ebd95a64bb2`)**: Stale `domid -> name` attribution across `domid` reuse in daemon-lifetime `QubesHost._stats_cache_data` (`qubes/app.py:604-616`, `qubes/api/admin.py:2618-2627`), enabling cross-qube `admin.vm.Stats` policy misattribution if a `domid` wraps around (after 32,751 creations on Xen without an intervening poll while the `domid` is absent) or on non-Xen libvirt.
- **Regression leads (`6`, deterministically reproduced in scratch unit tests / harnesses):**
  - **R1 (`qubes-core-admin`, `d4eb008c34e8`)**: `QubesVM.get_cputime()` (`qubes/vm/qubesvm.py:3146-3157`) and `AdminVM.get_cputime()` (`qubes/vm/adminvm.py:253-260`) divide nanoseconds by `1000000`, returning milliseconds instead of nanoseconds (1,000,000x unit mismatch against both prior behavior and the docstring added in the same commit).
  - **R2 (`qubes-core-admin`, `d4eb008c34e8`)**: `AdminVM.get_mem()` (`qubes/vm/adminvm.py:242-243`) and `AdminVM.get_cputime()` (`qubes/vm/adminvm.py:259-260`) lack missing-key (`self.xid not in info`), error-handling, and (for `get_cputime()`) `offline_mode`/`libvirt_domain is None` guards, raising `KeyError: 0` or `QubesException`.
  - **R3 (`qubes-core-admin`, `b49ff438b1c6` + `d4eb008c34e8`)**: If `get_vm_stats()` samples a domain while `get_name_from_domid(domid)` returns `None`, `QubesHost._stats_cache_data[domid]` stays permanently `{"name": None}` across TTL refreshes (`qubes/app.py:604-607, 621-623`), causing `QubesVM.get_mem()`, `QubesVM.get_cputime()`, and `admin.vm.CurrentState` (`qubes/vm/qubesvm.py:3134-3136, 3155-3157`) to raise unhandled `KeyError`.
  - **R4 (`qubes-core-admin`, `b49ff438b1c6` + `d4eb008c34e8`)**: Newly started running VMs report `mem=0` and `cputime=0` on `get_mem()`, `get_cputime()`, and `admin.vm.CurrentState` for up to `stats_interval` seconds (default 3s) because `get_vm_stats()` returns the pre-start cached snapshot (`qubes/app.py:507-509`, `qubes/vm/qubesvm.py:3133-3136`).
  - **R5 (`qubes-core-admin`, `b49ff438b1c6` + `1ebd95a64bb2`)**: `admin.vm.Stats` targeting a halted non-dom0 VM no longer raises `QubesVMNotRunningError` (`qubes/api/admin.py:2617-2623, 2674-2696`), and setting `stats_interval <= 0` (`qubes/app.py:1301-1307`) spins `admin.vm.Stats` at `asyncio.sleep(0)` and triggers `ZeroDivisionError` at `qubes/app.py:542` on identical monotonic ticks.
  - **R6 (`qubes-linux-utils`, PR `#150`, `384788e2375e`)**: `FILECOPY_SKIPPED` in `qrexec-lib/pack.c:107-109` exits via `call_error_handler` before checking `if (hdr.crc32 != crc32_sum)` at `qrexec-lib/pack.c:131-133`, masking a CRC-32 mismatch on non-skipped files in a transfer that also skipped an existing file.
- **Open-PR conflicts (`1` of `48` open PRs across the 7 active repos):**
  - `QubesOS/qubes-app-linux-usb-proxy#65` (`q-dev: list attachments from the cache again [bug:mid]`) conflicts with `7c09f19ec505` at `qubesusbproxy/tests.py:1034` and needs a rebase.
  - All other 47 open PRs (including `qubes-core-admin` perf PRs `#1046`, `#1047`, `#1049`, `#1050`, `#1051`, `qubes-app-linux-usb-proxy#66`, `qubes-video-companion#49`, `qubes-linux-utils#156`, and `qubes-desktop-linux-manager#365/#366/#368`) apply cleanly with no semantic regressions.

---

## Complete List of Commits Reviewed (47 commits across 7 repositories)

| Repo | Ref | Commit | Commit Date | Author | Subject | Verdict |
|---|---|---|---|---|---|---|
| `qubes-app-linux-usb-proxy` | `origin/main` | `7c09f19ec505` (commit) | 2026-12-22T09:28:21+09:00 | hippalectryon | usbproxy: skip a qube whose QubesDB is not ready | Clean (pre-existing RemoteVM note) |
| `qubes-core-admin` | `origin/main` | `f4313e562fcf` (merge) | 2026-12-22T17:39:43+01:00 | Marek Marczykowski-Górecki | Merge remote-tracking branch 'origin/pr/1040' | Clean (merge, test-only) |
| `qubes-core-admin` | `origin/main` | `e18088d9e56d` (commit) | 2026-12-16T12:28:53+01:00 | Janik Besendorf | tests: check GLX software rendering in each template | Clean (test-only) |
| `qubes-core-admin` | `origin/main` | `76417673f49b` (merge) | 2026-12-22T01:05:01+01:00 | Marek Marczykowski-Górecki | Merge remote-tracking branch 'origin/pr/1020' | Clean (merge) |
| `qubes-core-admin` | `origin/main` | `1639c2107168` (commit) | 2026-12-12T19:47:34+05:30 | jayesh v | Handle empty qubes group member list in AdminVM.run_service | Clean |
| `qubes-core-admin` | `origin/main` | `46dfea8e9bec` (merge) | 2026-12-22T01:03:45+01:00 | Marek Marczykowski-Górecki | Merge remote-tracking branch 'origin/pr/1019' | Clean (merge, our PR #1019) |
| `qubes-core-admin` | `origin/main` | `b19de0eb97eb` (commit) | 2026-12-16T10:41:29+01:00 | faycalbaklouti | tests: set an empty firewall rule list and empty notes | Clean (our PR #1019 test) |
| `qubes-core-admin` | `origin/main` | `1fa4384dfed6` (commit) | 2026-12-16T10:41:29+01:00 | faycalbaklouti | Allow empty payload in firewall.Set and notes.Set | Clean (our PR #1019 fix) |
| `qubes-core-admin` | `origin/main` | `d2b121747a34` (merge) | 2026-12-22T01:02:50+01:00 | Marek Marczykowski-Górecki | Merge remote-tracking branch 'origin/pr/859' | Leads S1, R1-R5 (merge PR #859) |
| `qubes-core-admin` | `origin/main` | `1ebd95a64bb2` (commit) | 2026-12-21T21:51:23+01:00 | Ben Grande | Protect stats cache from external access | Leads S1, R5 |
| `qubes-core-admin` | `origin/main` | `d4eb008c34e8` (commit) | 2026-12-21T21:51:11+01:00 | Ben Grande | Query stats cache when getting memory and CPU info | Leads R1, R2, R3, R4 |
| `qubes-core-admin` | `origin/main` | `b49ff438b1c6` (commit) | 2026-12-21T21:51:11+01:00 | Ben Grande | TTL cache VM statistics | Leads S1, R3, R5 |
| `qubes-core-admin` | `origin/main` | `965ef2d9be43` (merge) | 2026-12-21T21:23:42+01:00 | Marek Marczykowski-Górecki | Merge remote-tracking branch 'origin/pr/1039' | Clean (merge, test-only) |
| `qubes-core-admin` | `origin/main` | `54f58c9eaa11` (commit) | 2026-12-15T06:55:51+01:00 | Janik Besendorf | tests: force PackageKit metadata refresh for Arch Linux | Clean (test-only) |
| `qubes-core-admin` | `origin/main` | `6c77e3dfe40d` (merge) | 2026-12-21T20:19:42+01:00 | Marek Marczykowski-Górecki | Merge remote-tracking branch 'origin/pr/1038' | Clean (merge, test-only) |
| `qubes-core-admin` | `origin/main` | `11ee7d878e49` (commit) | 2026-12-15T14:21:09+09:00 | hippalectryon | tests: fail on an unraisable exception instead of reporting a leak | Clean (test-only) |
| `qubes-core-admin` | `origin/main` | `777ae11b3d03` (commit) | 2026-12-15T14:21:08+09:00 | hippalectryon | tests: let accepted connections attach before closing the test qubesd | Clean (test-only) |
| `qubes-core-admin` | `origin/main` | `1e951cc989bf` (commit) | 2026-12-17T02:42:35+01:00 | Marek Marczykowski-Górecki | Do not generate dispid = 0 | Clean (snapshot_diff) |
| `qubes-core-agent-linux` | `origin/main` | `d96a7b236e16` (merge) | 2026-12-21T21:43:43+01:00 | Marek Marczykowski-Górecki | Merge remote-tracking branch 'origin/pr/701' | Clean (merge) |
| `qubes-core-agent-linux` | `origin/main` | `a34ff5300ca6` (commit) | 2026-12-19T00:02:55+01:00 | Janik Besendorf | thunar: Match all PDF extension capitalizations | Clean |
| `qubes-core-agent-linux` | `origin/main` | `d8cb118076b9` (merge) | 2026-12-21T21:32:08+01:00 | Marek Marczykowski-Górecki | Merge remote-tracking branch 'origin/pr/708' | Clean (merge) |
| `qubes-core-agent-linux` | `origin/main` | `73b8a12310f6` (commit) | 2026-12-09T14:47:07+01:00 | Janik Besendorf | archlinux: generate python version constraint at build time | Clean (packaging) |
| `qubes-core-agent-linux` | `origin/main` | `f679d8d663f7` (merge) | 2026-12-21T21:26:49+01:00 | Marek Marczykowski-Górecki | Merge remote-tracking branch 'origin/pr/717' | Clean (merge) |
| `qubes-core-agent-linux` | `origin/main` | `3c4885b60551` (commit) | 2026-12-15T06:57:26+01:00 | Janik Besendorf | archlinux: preserve the update proxy environment in packagekitd | Clean |
| `qubes-desktop-linux-manager` | `origin/main` | `29328b587ebc` (merge) | 2026-12-22T19:58:00+01:00 | Marek Marczykowski-Górecki | Merge remote-tracking branch 'origin/pr/325' | Clean (merge) |
| `qubes-desktop-linux-manager` | `origin/main` | `b7bacb060ffe` (commit) | 2026-08-03T15:22:27+02:00 | Ben Grande | Import qubes code after gbulb | Clean |
| `qubes-doc` | `origin/main` | `e1c83cca8388` (merge) | 2026-12-21T15:45:49+00:00 | unman | Managing qube kernels - Correct name of package to install Reported in Forum by WHiteShadow Merge PR 1794 | Clean (docs merge) |
| `qubes-doc` | `origin/main` | `891bf4a1de59` (commit) | 2026-12-21T15:42:16+00:00 | unman | Managing qube kernels -  correct name of package to install | Clean (docs) |
| `qubes-doc` | `origin/dependabot/pip/docutils-0.23.1` | `bbd9ecd08393` (commit) | 2026-12-22T03:50:38+00:00 | dependabot[bot] | Bump docutils from 0.21.2 to 0.23.1 | Clean (non-default branch) |
| `qubes-doc` | `origin/r4.3` | `d11e1dcb3d0d` (commit) | 2026-12-21T15:27:34+00:00 | unman | Managing qube kernels -  correct name of package to install | Clean (non-default branch) |
| `qubes-linux-utils` | `origin/main` | `fc2391371f38` (commit) | 2026-12-22T00:23:43+01:00 | Marek Marczykowski-Górecki | ci: switch to devel | Clean (CI) |
| `qubes-linux-utils` | `origin/main` | `0c7a6dbaaa09` (commit) | 2026-12-21T23:28:49+01:00 | Marek Marczykowski-Górecki | version 4.4.1 | Clean (release packaging) |
| `qubes-linux-utils` | `origin/main` | `a896d0b0f4a6` (commit) | 2026-12-21T23:22:35+01:00 | Marek Marczykowski-Górecki | debian: bump version for introduced register_conflict_handler | Clean (packaging) |
| `qubes-linux-utils` | `origin/main` | `b759558b128d` (merge) | 2026-12-21T23:22:00+01:00 | Marek Marczykowski-Górecki | Merge remote-tracking branch 'origin/pr/157' | Clean (merge, our PR #157) |
| `qubes-linux-utils` | `origin/main` | `3f04e1ca55a1` (commit) | 2026-12-13T01:51:30+01:00 | faycalbaklouti | qrexec-lib: name the refused symlink, not its target | Clean (our PR #157 fix) |
| `qubes-linux-utils` | `origin/main` | `02ed8b5dc0f5` (merge) | 2026-12-21T21:56:18+01:00 | Marek Marczykowski-Górecki | Merge remote-tracking branch 'origin/pr/150' | Lead R6 (merge PR #150) |
| `qubes-linux-utils` | `origin/main` | `384788e2375e` (commit) | 2026-12-14T15:13:21+09:00 | hippalectryon | qrexec-lib: let the receiver decide what to do with existing files | Lead R6 (minor) |
| `qubes-video-companion` | `origin/main` | `7ac36a3ba6eb` (merge) | 2026-12-22T18:10:20+01:00 | Marek Marczykowski-Górecki | Merge remote-tracking branch 'origin/pr/51' | Clean (merge) |
| `qubes-video-companion` | `origin/main` | `44f57353dd70` (commit) | 2026-12-22T09:28:14+09:00 | hippalectryon | core3ext: skip a qube whose QubesDB is not ready | Clean (pre-existing RemoteVM note) |
| `qubes-video-companion` | `origin/main` | `df81145c56d8` (merge) | 2026-12-22T18:08:02+01:00 | Marek Marczykowski-Górecki | Merge remote-tracking branch 'origin/pr/50' | Clean (merge) |
| `qubes-video-companion` | `origin/main` | `8b09035d0386` (commit) | 2026-12-15T13:46:53+09:00 | hippalectryon | sender: keep running when the start notification can't be shown | Clean |
| `qubes-video-companion` | `origin/main` | `d1e6c90825bc` (merge) | 2026-12-22T18:06:42+01:00 | Marek Marczykowski-Górecki | Merge remote-tracking branch 'origin/pr/48' | Clean (merge, our PR #48) |
| `qubes-video-companion` | `origin/main` | `298f0b31c87f` (commit) | 2026-12-16T08:29:41+01:00 | faycalbaklouti | webcam: exit non-zero on unsupported port IDs | Clean (our PR #48 fix) |
| `qubes-video-companion` | `origin/main` | `dd7a87027f0e` (commit) | 2026-12-22T18:06:01+01:00 | Marek Marczykowski-Górecki | ci: drop R4.2 | Clean (CI) |
| `qubes-video-companion` | `origin/main` | `985f5bff31c6` (merge) | 2026-12-22T18:05:04+01:00 | Marek Marczykowski-Górecki | Merge remote-tracking branch 'origin/pr/47' | Clean (merge) |
| `qubes-video-companion` | `origin/main` | `9fdfdad2726d` (commit) | 2026-12-19T00:03:02+01:00 | Janik Besendorf | Split Arch video companion packages by role | Clean (packaging) |
| `qubes-video-companion` | `origin/main` | `f2c6a08253ba` (commit) | 2026-12-19T00:03:01+01:00 | Janik Besendorf | Split Debian video companion packages by role | Clean (packaging, snapshot_diff) |

---

## Per-Repository Security and Regression Audit

### 1. `qubes-core-admin` (`fb2b66d8a11b..f4313e562fcf`, 17 commits)

#### PR `#859` — VM statistics TTL cache (`b49ff438b1c6`, `d4eb008c34e8`, `1ebd95a64bb2`, merged via `d2b121747a34`)

**Security Lead S1 — Stale `domid -> name` attribution across `domid` reuse in persistent `_stats_cache_data` (low-likelihood on Xen)**
- **Locations:** `qubes/app.py:289-290` (`_stats_cache_time`, `_stats_cache_data`), `qubes/app.py:507-513`, `qubes/app.py:604-616` (`if domid in previous:`), `qubes/api/admin.py:2617-2627`.
- **Mechanism:** `QubesHost.get_vm_stats()` stores the latest stats map in `self._stats_cache_data` for the lifetime of `qubesd` with no invalidation hook on `domain-shutdown` or `domain-start`. On each refresh, `if domid in previous:` reuses `previous[domid]["name"]`, `is_stubdom`, `stubdom_xid`, `xs_meminfo`, and `xs_swapinfo` without checking whether `domid` still refers to the same qube. In `QubesAdminAPI._send_stats_single()`, both `only_vm` filtering (`only_vm.name != name`, line 2622) and qrexec policy filtering (`qubes.api.apply_filters([name], filters)`, line 2626) key strictly on `vm_info["name"]`.
- **Threat-model assessment:** If a `domid` previously belonging to `untrusted` is destroyed and reassigned to a more sensitive qube (e.g. `vault`) without an intervening `get_vm_stats()` refresh in which that `domid` was absent, `get_vm_stats()` permanently reports `vault`'s CPU and memory telemetry under `name="untrusted"`, bypassing `admin.vm.Stats` policy filters for a caller permitted only to observe `untrusted` (e.g., a restricted GuiVM or management qube). On Xen, domids increment sequentially up to `DOMID_FIRST_RESERVED - 1` (`32751`) before wrapping, so this precondition requires wraparound on a long-running system (most plausible on headless dom0 where `admin.vm.Stats` is not continuously polling) or a non-Xen libvirt backend where domids reuse promptly. The underlying `if domid in previous:` reuse already existed per-connection before PR `#859`, but PR `#859` promotes `previous` to a persistent daemon-wide cache across all clients and `CurrentState` queries.
- **Deterministic verification (`logs/core_admin_pre_post_repro.log`, `T6`):** With `domid=9` initially mapped to `untrusted` (`mem=400000`) and then reassigned to `vault` (`mem=2048000`) across a TTL expiry, `get_vm_stats()` returned `info2[9]['name'] == 'untrusted'` with `memory_assigned_usable == 2048000`.
- **Remediation direction (for a Claude lane):** Invalidate or prune `domid` from `QubesHost._stats_cache_data` on `domain-shutdown` / `domain-start`, or verify the domain identity (e.g. UUID/name) instead of trusting `domid` alone across polls.

**Regression R1 — `get_cputime()` returns milliseconds instead of nanoseconds (1,000,000x unit mismatch)**
- **Locations:** `qubes/vm/qubesvm.py:3146-3157`, `qubes/vm/adminvm.py:253-260`, `qubes/api/admin.py:2714`.
- **Mechanism:** `QubesHost.get_vm_stats()` stores `info[domid]["cpu_time"]` in nanoseconds (`qubes/app.py:464, 676`), matching pre-`d4eb008c` `libvirt_domain.info()[4]` (also nanoseconds). Commit `d4eb008c34e8` updated `QubesVM.get_cputime()`'s docstring to `:returns: CPU time usage in nanosecond` and stated in its commit message that the unit changed from microseconds to nanoseconds, but implemented `return int(info[self.xid]["cpu_time"] / 1000000)` in both `QubesVM.get_cputime()` and `AdminVM.get_cputime()`, dividing nanoseconds by `10^6` and returning **milliseconds**.
- **Deterministic verification (`logs/core_admin_pre_post_repro.log`, `T1`):**
  - PRE (`1e951cc989bf`): `QubesVM.get_cputime()` returned `2849496569205`; `AdminVM.get_cputime()` returned `9000000000000`.
  - POST (`f4313e562fcf`): `QubesVM.get_cputime()` returned `2849496` (while docstring reads `:returns: CPU time usage in nanosecond`); `AdminVM.get_cputime()` returned `9000000`.
- **Cross-repo impact:** No in-tree Qubes client currently parses `cputime` from `admin.vm.CurrentState` (confirmed via cross-repo grep across all 259 repos), so immediate user-facing breakage is limited to external scripts/tools calling `admin.vm.CurrentState` or `vm.get_cputime()`, plus docstring/API contract mismatch.
- **Remediation direction:** Either return raw `int(info[self.xid]["cpu_time"])` (nanoseconds, matching prior API and new docstring) or update the docstring and API docs explicitly to milliseconds if millisecond parity with `admin.vm.Stats` is desired.

**Regression R2 — `AdminVM.get_mem()` and `AdminVM.get_cputime()` missing-key, offline-mode, and error-handling regressions**
- **Locations:** `qubes/vm/adminvm.py:238-243`, `qubes/vm/adminvm.py:253-260`.
- **Mechanism:**
  - `AdminVM.get_mem()` guards `offline_mode` and `libvirt_domain is None`, then unconditionally indexes `info[self.xid]["memory_assigned_usable"]` without `if self.xid not in info: return 0` (unlike `QubesVM.get_mem()`).
  - `AdminVM.get_cputime()` omits `offline_mode`, `libvirt_domain is None`, `self.xid not in info`, and the prior `except libvirt.libvirtError: return 0` handler.
- **Deterministic verification (`logs/core_admin_pre_post_repro.log`, `T2`):**
  - PRE (`1e951cc989bf`): `AdminVM.get_cputime()` returned `0` on `libvirtError`.
  - POST (`f4313e562fcf`): `AdminVM.get_mem()` and `AdminVM.get_cputime()` raised `KeyError: 0` when `info` lacked `0` (e.g., empty stats / non-Xen); in `offline_mode=True`, `AdminVM.get_cputime()` raised `QubesException: VMM operations disabled in offline mode` (whereas `AdminVM.get_mem()` returns `4242`).
- **Remediation direction:** Guard `offline_mode`, `libvirt_domain is None`, and `self.xid not in info` (returning `0`) in `AdminVM.get_mem()` and `AdminVM.get_cputime()`.

**Regression R3 — Permanent `{"name": None}` cache entry causes `KeyError` in `QubesVM.get_mem()`, `QubesVM.get_cputime()`, and `admin.vm.CurrentState`**
- **Locations:** `qubes/app.py:604-607, 621-623`; `qubes/vm/qubesvm.py:3134-3136, 3155-3157`; `qubes/api/admin.py:2711-2717`.
- **Mechanism:** When `get_vm_stats()` sees a `domid` whose `get_name_from_domid(domid)` returns `None`, it stores `current[domid] = {"name": None}` and `continue`s without setting `memory_assigned_usable` or `cpu_time`. On every subsequent refresh, `if domid in previous:` copies `None` and `continue`s forever without re-querying XenStore. Because `QubesVM.get_mem()` and `QubesVM.get_cputime()` only check `if self.xid not in info:`, indexing `info[self.xid]["memory_assigned_usable"]` / `info[self.xid]["cpu_time"]` raises an unhandled `KeyError`, breaking `admin.vm.CurrentState` (`qvm-check`, `qvm-run`, `qvm-ls`, `qubes-manager`) for that qube until shutdown.
- **Scope note:** During normal `qubesd`-managed `vm.start()`, `libvirt_domain.createWithFlags()` and `create_xs_entries()` execute synchronously before any `await` (`qubes/vm/qubesvm.py:1641-1646`), which prevents `get_vm_stats()` from running mid-creation in normal startups; the trigger window is limited to externally created domains or transient XenStore read misses.
- **Deterministic verification (`logs/core_admin_pre_post_repro.log`, `T3`):**
  - PRE (`1e951cc989bf`): Even with `info2[7] == {'name': None}`, `vm.get_mem()` returned `512000` and `vm.get_cputime()` returned `2000000000`.
  - POST (`f4313e562fcf`): Even after `get_name_from_domid(7)` returned `'test-vm1'` and TTL expired, `info2[7]` remained `{'name': None}`, `vm.get_mem()` raised `KeyError: 'memory_assigned_usable'`, and `vm.get_cputime()` raised `KeyError: 'cpu_time'`.
- **Remediation direction:** Do not retain `{"name": None}` entries in `_stats_cache_data` (or re-query `get_name_from_domid()` when `previous[domid]["name"] is None`), and check `.get("memory_assigned_usable", 0)` / `.get("cpu_time", 0)` defensively in `get_mem()`/`get_cputime()`.

**Regression R4 — Newly started running VM returns `mem=0` and `cputime=0` for up to `stats_interval` seconds**
- **Locations:** `qubes/app.py:507-509`, `qubes/vm/qubesvm.py:3133-3136, 3154-3157`.
- **Mechanism:** If `_stats_cache_data` was populated right before a qube started, calls to `vm.get_mem()`, `vm.get_cputime()`, or `admin.vm.CurrentState` within `stats_interval` (default 3s) hit the valid cache where `self.xid` is absent and return `0` even though `power_state=Running` (`qvm-ls -O NAME,STATE,MEMORY` displays `0` MiB for a running VM).
- **Deterministic verification (`logs/core_admin_pre_post_repro.log`, `T4`):**
  - PRE (`1e951cc989bf`): `get_mem()=512000`, `get_cputime()=3000000000`.
  - POST (`f4313e562fcf`): `get_mem()=0`, `get_cputime()=0`.
- **Remediation direction:** Invalidate `_stats_cache_time` on `domain-start` (or bypass cache in `get_vm_stats()` when a running VM's `xid` is missing).

**Regression R5 — `admin.vm.Stats` on a halted VM no longer raises `QubesVMNotRunningError`, and `stats_interval <= 0` causes spin / `ZeroDivisionError`**
- **Locations:** `qubes/api/admin.py:2617-2623, 2674-2696`; `qubes/app.py:540-542, 1301-1307`.
- **Mechanism:**
  1. `b49ff438b1c6` removed `only_vm` handling (including `if xid < 0: raise qubes.exc.QubesVMNotRunningError(only_vm)`) from `get_vm_stats()`. Calling `admin.vm.Stats` targeting a halted non-dom0 VM now emits `connection-established` and loops indefinitely with zero events instead of failing with `QubesVMNotRunningError`.
  2. `stats_interval` (`qubes/app.py:1301-1307`) accepts any `int` including `<= 0`. With `stats_interval <= 0`, `admin.vm.Stats` loops on `await asyncio.sleep(0)` (100% CPU) and back-to-back calls within the same monotonic tick hit `time_diff == 0.0` and raise `ZeroDivisionError` at `qubes/app.py:542`. (Dom0-only property, so reliability/validation bug rather than guest-to-dom0 security.)
- **Deterministic verification (`logs/core_admin_t5_verify.log`, `logs/core_admin_pre_post_repro.log` `T7`):**
  - `T5` PRE: `RAISED QubesVMNotRunningError: Domain not running (either powered off or paused): 'test-vm1'`.
  - `T5` POST: `DID NOT RAISE (events sent=0)`.
  - `T7` PRE: `OK`; `T7` POST: `RAISED ZeroDivisionError: float division by zero`.

**Verified-clean checks on `qubes-core-admin` PR `#859` and remaining commits:**
- Thread/async safety: `qubesd` runs on a single-threaded asyncio event loop; `get_vm_stats()` is synchronous with no `await` inside, and no worker thread (`run_in_executor` / `threading.Thread`) invokes `get_vm_stats()`, `get_mem()`, or `get_cputime()`.
- Dead-domain memory leak: None; each refresh constructs a fresh `current = {}` and replaces `self._stats_cache_data = current`, dropping exited domains.
- `qmemman` / `get_mem_static_max`: Neither calls `get_vm_stats()`.
- Shared mutable dict: No in-repo caller mutates the dict returned by `get_vm_stats()`.
- Upstream unit tests on `f4313e562fcf` (`logs/core_admin_and_usb_tests.log`): `qubes/tests/app.py -k get_vm_stats` (4/4 pass), `qubes/tests/vm/adminvm.py` (21/21 pass, 2 skipped), `qubes/tests/api_admin.py` stats/current_state/firewall/notes subset (8/8 pass, including our merged PR `#1019`).
- Other commits (`1e951cc989bf` dispid>=1, PR `#1019`, PR `#1020`, PR `#1038`, PR `#1039`, PR `#1040`): verified clean.

---

### 2. `qubes-linux-utils` (`3272160ced6a..fc2391371f38`, 7 commits)

**Regression R6 (minor) — `FILECOPY_SKIPPED` short-circuits CRC-32 verification in `pack.c:wait_for_result()` (`384788e2375e`, PR `#150`)**
- **Locations:** `qrexec-lib/pack.c:107-109, 131-133`; `qrexec-lib/unpack.c:526-535`.
- **Mechanism:** Unlike abort errors (`EEXIST`, `ENOSPC`) that terminate mid-transfer, `FILECOPY_SKIPPED` (`ECANCELED`) is returned after the full transfer finishes (`end_of_transfer_marker_seen == 1`) with non-skipped files already written to disk. Because `wait_for_result()` runs `switch (hdr.error_code)` -> `case FILECOPY_SKIPPED: call_error_handler(...)` (which calls `exit(1)`) *before* `if (hdr.crc32 != crc32_sum)`, a CRC-32 mismatch affecting a copied file in a transfer that also skipped another file reports only that files were skipped rather than `File transfer failed: checksum mismatch`.
- **Deterministic verification (`logs/linux_utils_harness.log`, `Case 6`):** Feeding `result_header{error_code=FILECOPY_SKIPPED, crc32=0xDEADBEEF}` to `wait_for_result()` printed `"Some files were not copied: they already exist in the target qube and were skipped there"` and exited 1 without reporting checksum mismatch.
- **Additional minor observations on `384788e2375e` (tracker-only, non-security):**
  - Cosmetic: when `verbose == 1`, `qrexec-lib/unpack.c:495-496` still prints `untrusted_namebuf` to `stderr` even when the file was skipped or saved under a renamed path (verified in `Case 2`).
  - Privacy note: `qrexec-lib/unpack.c:311` writes `%s: saved as %s
` (including the receiver user's chosen `new_name`) to `stderr`, which qrexec sends back to the sender qube (intentional per commit message: "Each choice is printed on stderr, which the sender sees").

**Verified-clean checks on `qubes-linux-utils` (`384788e2375e`, `3f04e1ca55a1`, `a896d0b0f4a6`, `0c7a6dbaaa09`, `fc2391371f38`):**
- Built `qrexec-lib` with default flags (`make NO_REBUILD_TABLE=1 all check`: 0 warnings, `validator-test` passes) and with `-Wall -Wextra -Werror -fsanitize=address,undefined` (`logs/linux_utils_tests.log`, `logs/linux_utils_harness.log`).
- `CONFLICT_OVERWRITE` on an existing symlink pointing outside `QubesIncoming` unlinks the symlink via `unlinkat(dirfd, name, 0)` and creates a new regular file via `O_CREAT | O_EXCL | O_NOFOLLOW` / `linkat`, leaving the outside target untouched (verified in `Case 1`).
- `CONFLICT_OVERWRITE` on an existing directory aborts with `EEXIST` (`can_overwrite == 0`, verified in `Case 4`).
- `CONFLICT_RENAME` rejects `../evil`, `/`, `.`, `..`, and empty names via `valid_new_name()` and handles 255-byte filenames in `suggest_name()` without buffer overflow or UTF-8 boundary corruption (verified in `Case 3`, 5/5 consecutive deterministic ASan/UBSan runs).
- `CONFLICT_SKIP` accounts `total_bytes` before skipping (cannot bypass `bytes_limit`) and keeps CRC in sync on both `use_tmpfile == 0` (`discard_data()`) and `use_tmpfile == 1` (`O_TMPFILE` closed unlinked) (verified in `Case 2`).
- Merged PR `#157` (`3f04e1ca55a1`) landed cleanly at `qrexec-lib/unpack.c:459`: refused symlink `/etc/passwd` at `mybadlink` returns `ENOLINK` with `last_filename="mybadlink"` (verified in `Case 5`).
- Packaging `a896d0b0f4a6` (`debian/libqubes-rpc-filecopy2.shlibs` bumped to `>= 4.4.1`) and `0c7a6dbaaa09` (`version 4.4.1`) verified clean; `nm -D libqubes-rpc-filecopy.so.2` confirms `register_conflict_handler` is exported (`T`).

---

### 3. `qubes-app-linux-usb-proxy` (`becd0b53afff..7c09f19ec505`, 1 commit)

- **`7c09f19ec505` ("usbproxy: skip a qube whose QubesDB is not ready"):** Verified clean.
  - Checking `getattr(vm, "untrusted_qdb", None) is None` (`qubesusbproxy/core3ext.py:615`) and `vm.untrusted_qdb is None` (`qubesusbproxy/core3ext.py:641`) matches `qubes/ext/block.py` and prevents `AttributeError` while a qube is starting (before `qubesdb-daemon` starts, when `QubesVM.untrusted_qdb` returns `None`, `qubes/vm/qubesvm.py:1203-1213`) or during `domain-load`.
  - Does not hide attached USB devices or weaken detach/security checks: a starting qube whose QubesDB is not yet up cannot advertise or hold attached USB devices, and if a running qube's QubesDB daemon crashed prior to `domain-load`, the previous code crashed `qubesd` startup instead.
  - Upstream `TC_30_USBProxy_core3` passes 18/18 including new `test_040_qdb_available`, `test_041_qdb_not_ready`, and `test_042_domain_load_qdb_not_ready` (`logs/core_admin_repro_and_usb.log`).
  - Minor pre-existing observation (not a regression): `on_device_get_usb()` (`core3ext.py:641`) accesses `vm.untrusted_qdb` directly instead of `getattr(vm, "untrusted_qdb", None)`, so passing a `RemoteVM` (which has no `untrusted_qdb` attribute, `qubes/vm/remotevm.py:26-90`) still raises `AttributeError` (verified in `logs/core_admin_pre_post_repro.log` section `D`).
  - **Open-PR conflict:** Breaks mergeability of our open PR `QubesOS/qubes-app-linux-usb-proxy#65` at `qubesusbproxy/tests.py:1034` (see Open-PR Compatibility section).

---

### 4. `qubes-video-companion` (`b9a06e94a758..7ac36a3ba6eb`, 10 commits)

- **`44f57353dd70` ("core3ext: skip a qube whose QubesDB is not ready"):** Verified clean (`core3ext/qvc/__init__.py:279, 303`). Same guard and rationale as `usb-proxy` `7c09f19`; verified with QubesDB ready, QubesDB `None`, and `domain-load` in `logs/video_companion_tests.log`. Same pre-existing `RemoteVM` `AttributeError` observation at line 303 (`logs/core_admin_pre_post_repro.log` section `D`).
- **`8b09035d0386` ("sender: keep running when the start notification can't be shown"):** Verified clean (`sender/service.py:51-54`). Catches `GLib.Error` on `Notify.Notification.show()`; the tray icon (`sender/service.py:56`) and dom0 qrexec policy confirmation remain in place, so a remote qube cannot silently stream without dom0 user consent.
- **`298f0b31c87f` (our merged PR `#48`):** Clean (`sender/webcam.py:42` exits 1 on unsupported port IDs).
- **`f2c6a08253ba` & `9fdfdad2726d` (Debian & Arch role-split packages):** Verified clean. `Makefile` split targets (`install-vm-sender`, `install-vm-receiver`, `install-vm-docs`, `install-sender`, `install-webcam-attach`, `install-docs`) preserve exact file sets for Fedora RPM, Debian (`dh_missing --fail-missing` + `Breaks`/`Replaces`), and Arch (`archlinux/PKGBUILD.in` passes `bash -n`, `logs/syntax_checks.log`).
- **`dd7a87027f0e` (CI drop R4.2):** CI-only, clean.

---

### 5. `qubes-core-agent-linux` (`df0029e443cf..d96a7b236e16`, 6 commits)

- **`3c4885b60551` (`network/update-proxy-configs:135-142`):** Verified clean. `ExecStart=/usr/lib/packagekitd --keep-environment` is gated inside `if [ -d /etc/pacman.d ]; then` (Arch-only, cannot affect Fedora/Debian `/usr/libexec/packagekitd`), preserving only systemd's `ALL_PROXY`/`NO_PROXY` drop-in variables. `bash -n` passes (`logs/syntax_checks.log`).
- **`73b8a12310f6` (`archlinux/PKGBUILD.in:60-82`):** Verified clean. Dynamic `python>=X.Y` / `python<X.(Y+1)` constraint; `bash -n` passes.
- **`a34ff5300ca6` (`qubes-rpc/thunar/uca_qubes.xml:48`):** Verified clean. Lists all 8 case combinations of `*.pdf`; XML fragment parses cleanly.

---

### 6. `qubes-desktop-linux-manager` (`e6af4d5c4268..29328b587ebc`, 2 commits)

- **`b7bacb060ffe` (PR `#325`, "Import qubes code after gbulb"):** Verified clean. Reorders `qubesadmin`/`qui` imports after `GLibEventLoopPolicy()`/`gbulb.install()` in `qui/clipboard.py`, `qui/devices/device_widget.py`, `qui/tray/domains.py`, `qui/tray/updates.py`, and `qui/updater/updater.py`. All 5 files compile cleanly (`logs/syntax_checks.log`), with no symbol referenced before its import.

---

### 7. `qubes-doc` (`bb0b571aba00..e1c83cca8388` + non-default branches, 4 commits)

- **`891bf4a1de59` (main) / `d11e1dcb3d0d` (`origin/r4.3`):** Docs-only correction (`pvgrub2-pvh` -> `grub2-xen-pvh`) in `user/advanced-topics/managing-vm-kernels.rst`. Clean.
- **`bbd9ecd08393` (`origin/dependabot/pip/docutils-0.23.1`):** Non-default dependabot branch bumping `docutils` in `requirements.txt`. Clean.

---

## Open-PR Conflict and Semantic Interaction Check (`GITHUB-SNAPSHOT`)

Checked all **48 open PRs** in `/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT/INDEX.json` (taken `2026-12-22T18:47:38Z`, 226 items total) targeting the 7 active repositories by applying each PR's `.diff` against current `origin/<default_branch>` (`git apply --check`, full JSON in `logs/pr_conflicts.json`) and inspecting overlapping hunks semantically:

- **Conflict (`1` PR):**
  - **`QubesOS/qubes-app-linux-usb-proxy#65`** (`q-dev: list attachments from the cache again [bug:mid]`): **`CONFLICT`** against `7c09f19ec505` at `qubesusbproxy/tests.py:1034` (both add test methods immediately after `test_030_on_domain_shutdown_frontend`). In `qubesusbproxy/core3ext.py`, hunks apply cleanly and are semantically compatible with `7c09f19ec505` (`on_domain_init_load` stores `{}` when `untrusted_qdb is None` and `on_qdb_change` populates `devices_cache` once QubesDB comes up). Action needed: rebase `#65` onto `7c09f19ec505` in a dedicated lane.
- **No conflicts, no semantic regressions (`47` PRs):**
  - **`qubes-core-admin` perf PRs (`#1046`, `#1047`, `#1049`, `#1050`, `#1051`)**: All 5 apply cleanly (`clean_apply`, `MERGEABLE`) against `f4313e562fcf`. None touch `QubesHost.get_vm_stats()`, `AdminVM.get_mem()`/`get_cputime()`, `QubesVM.get_mem()`/`get_cputime()`, or `admin.vm.Stats`; `#1051`'s `qubes/tests/api_admin.py` changes (`vm_mock.sort_key`) do not interact with merged `#1019` (`firewall.Set`/`notes.Set`) or `#859`.
  - **`qubes-app-linux-usb-proxy#66`**, **`qubes-video-companion#49`**: Both apply cleanly and touch different methods (`_load_interfaces_from_qubesdb`, `_get_parent_device`/`formats`) from `7c09f19`/`44f5735`.
  - **`qubes-linux-utils#156`**: Applies cleanly; replacing `Crc32_ComputeBuf()` with zlib `crc32()` is drop-in compatible with `384788e2375e`'s `discard_data()` -> `read_all_with_crc()`.
  - **`qubes-desktop-linux-manager#365`, `#366`, `#368`**: All apply cleanly; `#365`'s added import (`qui/clipboard.py:63`) remains below `GLibEventLoopPolicy()`/`gbulb.install()`, preserving PR `#325`'s invariant.

| PR | Base | Merge / Apply Check | Overlapping Files | Title |
|---|---|---|---|---|
| `QubesOS/qubes-core-admin#1051` | `main` | `clean_apply` (snapshot `MERGEABLE`) | `qubes/api/admin.py`, `qubes/app.py`, `qubes/tests/api_admin.py`, `qubes/tests/app.py`, `qubes/vm/adminvm.py`, `qubes/vm/qubesvm.py` | Sort qubes by a key instead of comparisons [perf:low] |
| `QubesOS/qubes-core-admin#1050` | `main` | `clean_apply` (snapshot `MERGEABLE`) | `qubes/api/admin.py`, `qubes/tests/__init__.py` | Read each entry point group once [perf:low] |
| `QubesOS/qubes-core-admin#1049` | `main` | `clean_apply` (snapshot `MERGEABLE`) | `qubes/app.py`, `qubes/tests/app.py` | Check for netvm loops by walking up the netvm chain [perf:low] |
| `QubesOS/qubes-core-admin#1048` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | tests: check freeing grants another qube still maps [bug:mid] |
| `QubesOS/qubes-core-admin#1047` | `main` | `clean_apply` (snapshot `MERGEABLE`) | `qubes/tests/vm/adminvm.py`, `qubes/vm/adminvm.py` | Speed up PCI and block device listings [perf:low] |
| `QubesOS/qubes-core-admin#1046` | `main` | `clean_apply` (snapshot `MERGEABLE`) | `qubes/app.py`, `qubes/tests/app.py` | Look up qubes by name without sorting them [perf:low] |
| `QubesOS/qubes-core-admin#1045` | `release4.3` | `no_diff` (snapshot `MERGEABLE`) | none | Wait for a start in progress in DispVM.cleanup() [bug:mid] |
| `QubesOS/qubes-core-admin#1044` | `main` | `clean_apply` (snapshot `MERGEABLE`) | `qubes/app.py`, `qubes/tests/app.py` | Detach the old net qube in property-set:netvm [bug:low] |
| `ben-grande/qubes-core-admin#1` | `cache-devices-xml` | `no_diff` (snapshot `MERGEABLE`) | none | Replace device caches with one lookup per listing [perf:low] |
| `QubesOS/qubes-core-admin#1042` | `main` | `clean_apply` (snapshot `MERGEABLE`) | `qubes/tests/app.py` | Block a qube's address in the netvm it leaves [sec:low] |
| `QubesOS/qubes-core-admin#1041` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | Set active_template before template changes [bug:low] |
| `QubesOS/qubes-doc#1788` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | Emergency restore v4: extract only verified parts [sec:low] |
| `QubesOS/qubes-core-admin#1036` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | Drop expired firewall rules on resume [sec:low] |
| `QubesOS/qubes-core-admin#1032` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | Let only dom0 change backup-restore-* tags [sec:low] |
| `QubesOS/qubes-core-admin#1030` | `main` | `clean_apply` (snapshot `MERGEABLE`) | `qubes/tests/api_admin.py` | backup: don't chown dom0 home before backup [bug:mid] |
| `QubesOS/qubes-core-admin#1029` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | tests: change netvm of a running HVM [sec:mid] |
| `QubesOS/qubes-desktop-linux-manager#368` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | updater: refresh details pane on selection changes [bug:low] |
| `QubesOS/qubes-core-admin#1026` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | Allow reading default templates in paranoid mode restore [bug:high] |
| `QubesOS/qubes-core-admin#1025` | `main` | `clean_apply` (snapshot `MERGEABLE`) | `qubes/tests/api_admin.py` | Tolerate created-by-* tags naming removed qubes [bug:mid] |
| `QubesOS/qubes-core-admin#1024` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | backup: don't hang on failure or cancellation [bug:mid] |
| `QubesOS/qubes-core-admin#1023` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | Limit the number of features in qubes.FeaturesRequest [bug:low] |
| `QubesOS/qubes-core-admin#1022` | `main` | `clean_apply` (snapshot `MERGEABLE`) | `qubes/api/admin.py`, `qubes/tests/api_admin.py` | api/admin: do not send features-request on admin.Events [bug:mid] |
| `QubesOS/qubes-core-agent-linux#715` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | qubes-open: refuse to open desktop entries [sec:mid] |
| `QubesOS/qubes-core-admin#1021` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | Honor backend read-only mode for required block devices [bug:low] |
| `QubesOS/qubes-app-linux-usb-proxy#66` | `main` | `clean_apply` (snapshot `MERGEABLE`) | `qubesusbproxy/core3ext.py`, `qubesusbproxy/tests.py` | q-dev: treat a malformed USB interfaces value as unknown [bug:mid] |
| `QubesOS/qubes-core-agent-linux#714` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | firewall: match IPv6 protocol with meta l4proto [sec:low] |
| `QubesOS/qubes-core-admin#1018` | `release4.3` | `no_diff` (snapshot `MERGEABLE`) | `qubes/vm/qubesvm.py` | qubesvm: restore get_power_state() docstring rows [bug:low] |
| `QubesOS/qubes-core-agent-linux#712` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | archlinux: stop trusting the published pacman master key [sec:high] |
| `QubesOS/qubes-desktop-linux-manager#366` | `main` | `clean_apply` (snapshot `MERGEABLE`) | `qui/devices/device_widget.py` | qui-devices: escape device names before Pango markup [bug:low] |
| `QubesOS/qubes-video-companion#49` | `main` | `clean_apply` (snapshot `MERGEABLE`) | `core3ext/qvc/__init__.py` | Ignore malformed webcam parent and format entries [bug:low] |
| `QubesOS/qubes-app-linux-usb-proxy#65` | `main` | `CONFLICT` (snapshot `CONFLICTING`) -- conflicts at `qubesusbproxy/tests.py:1034` | `qubesusbproxy/core3ext.py`, `qubesusbproxy/tests.py` | q-dev: list attachments from the cache again [bug:mid] |
| `QubesOS/qubes-core-agent-linux#711` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | network: delete DNS conntrack entries when DNS servers change [bug:mid] |
| `QubesOS/qubes-core-agent-linux#710` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | network: load qubes-ipv6-disabled.nft when IPv6 is off [bug:mid] |
| `QubesOS/qubes-core-admin#1017` | `main` | `clean_apply` (snapshot `MERGEABLE`) | `qubes/api/admin.py`, `qubes/tests/api_admin.py` | Reject unknown CheckWithTemplate options [sec:low] |
| `QubesOS/qubes-core-admin#1016` | `main` | `clean_apply` (snapshot `MERGEABLE`) | `qubes/tests/__init__.py` | Stop waiting for a clockvm that never answers [bug:mid] |
| `QubesOS/qubes-core-admin#1015` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | Discard preloaded disposables with outdated firewall rules [sec:mid] |
| `QubesOS/qubes-core-admin#1014` | `main` | `clean_apply` (snapshot `MERGEABLE`) | `qubes/tests/app.py` | Sync guivm and audiovm tags after cloning properties [sec:low] |
| `QubesOS/qubes-core-admin#1011` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | Refuse to start a qube with an IP in use on its netvm [bug:low] |
| `QubesOS/qubes-desktop-linux-manager#365` | `main` | `clean_apply` (snapshot `MERGEABLE`) | `qui/clipboard.py` | Record dom0 text copies in the global clipboard metadata [bug:mid] |
| `QubesOS/qubes-core-agent-linux#709` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | mount-dirs: do not reload systemd configuration [perf:low] |
| `QubesOS/qubes-linux-utils#156` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | Faster file copy checksum and 64 KiB chunks [perf:low] |
| `QubesOS/qubes-core-agent-linux#707` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | Start the printer applet only if the cups service is enabled [perf:low] |
| `QubesOS/qubes-core-agent-linux#705` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | network: drop unsolicited forwarding from uplinks by default [bug:mid] |
| `QubesOS/qubes-core-agent-linux#704` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | firewall: fix port-range check and portless conntrack drop [sec:mid] |
| `QubesOS/qubes-core-admin#1000` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | Save firewall rules cloned from the disposable template [sec:mid] |
| `QubesOS/qubes-core-admin#999` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | firewall: schedule rule expiry on load and clone [sec:mid] |
| `QubesOS/qubes-core-admin#997` | `main` | `clean_apply` (snapshot `MERGEABLE`) | none | Deny qubes.ConnectUDP by default like qubes.ConnectTCP [feat:mid] |
| `QubesOS/qubes-core-agent-linux#703` | `main` | `clean_apply` (snapshot `MERGEABLE`) | `archlinux/PKGBUILD.in` | Add qubes.ConnectUDP and qvm-connect-udp [feat:mid] |

---

## Artifacts in `logs/`

- `logs/refresh_repos.log`, `logs/refresh_delta.tsv`: `refresh_repos.sh` output (`repos=259 changed=0 failed=0`).
- `logs/commits_enum.json`: Complete 3-way commit enumeration across all 259 clones.
- `logs/pr_conflicts.json`: Open-PR `git apply --check` and file-overlap results for all 48 PRs in active repos.
- `logs/core_admin_and_usb_tests.log`, `logs/core_admin_repro_and_usb.log`, `logs/core_admin_qubesvm_tests.log`: Upstream pytest runs for `qubes-core-admin` and `qubes-app-linux-usb-proxy`.
- `logs/core_admin_pre_post_repro.log`, `logs/core_admin_t5_verify.log`: Deterministic PRE (`1e951cc989bf`) vs POST (`f4313e562fcf`) verification for `qubes-core-admin` PR `#859` leads `S1` and `R1`-`R5`, plus `RemoteVM` checks on `usb-proxy` and `video-companion`.
- `logs/linux_utils_tests.log`, `logs/linux_utils_harness.log`: `qubes-linux-utils` default + ASan/UBSan builds, `nm -D` exports, `validator-test`, and 6-case C harness for PR `#150` and PR `#157`.
- `logs/video_companion_tests.log`, `logs/syntax_checks.log`: `qubes-video-companion` QubesDB-`None` tests and bash/XML/Python syntax verification.
