# UPSTREAM-DELTA-20261222 Summary

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication 2026-12-22T19:33Z

Refreshed all **259** audited clones in `/srv/qubes-lab/repos/` on `aws` cleanly (`refresh_repos.sh`: `repos=259 changed=0 failed=0`, `2026-12-22T19:33Z`) and audited every commit merged or pushed since `2026-12-21T10:30:00Z` (including earlier-authored merge-commit parents and direct SHA diff against `UPSTREAM-DELTA/20261221T1030Z`). **7 repositories** had new activity totaling **47 commits** (45 default-branch commits + 2 non-default-branch commits in `qubes-doc`).

## Key Findings (Tracker-Only; Nothing Posted, Pushed, or Queued)

1. **`qubes-core-admin` PR `#859` (`b49ff438b1c6`, `d4eb008c34e8`, `1ebd95a64bb2`) — 1 low-likelihood security lead (`S1`) and 5 verified regression leads (`R1`-`R5`):**
   - **S1 (low-likelihood cross-qube `admin.vm.Stats` misattribution on `domid` reuse):** `QubesHost._stats_cache_data` is now a daemon-lifetime cache with no `domain-shutdown`/`domain-start` invalidation, and `qubes/app.py:604-616` reuses `previous[domid]["name"]` across polls; if a `domid` wraps around (32,751 creations on Xen without an intervening poll while absent, or on non-Xen libvirt), a new qube's stats are emitted under the old qube's name and bypass `only_vm`/`apply_filters` (`T6`). Needs an independent Claude verifier before any upstream action.
   - **R1 (`get_cputime()` 1,000,000x unit mismatch):** `qubes/vm/qubesvm.py:3157` and `qubes/vm/adminvm.py:260` divide nanosecond `cpu_time` by `1000000`, returning milliseconds (`2849496` vs PRE `2849496569205`) while the newly updated docstring says `nanosecond` (`T1`).
   - **R2 (`AdminVM.get_mem()` / `AdminVM.get_cputime()` missing guards):** `qubes/vm/adminvm.py:242-243, 259-260` omit `self.xid not in info` (raising `KeyError: 0`) and `get_cputime()` omits `offline_mode`, `libvirt_domain is None`, and `libvirtError` fallback (`T2`).
   - **R3 (permanent `{"name": None}` cache poisoning -> `KeyError` on `admin.vm.CurrentState`):** `qubes/app.py:604-607, 621-623` keeps `{"name": None}` forever across TTL refreshes, causing `QubesVM.get_mem()`/`get_cputime()` (`qubes/vm/qubesvm.py:3134-3136, 3155-3157`) to raise `KeyError` (`T3`; narrowed in normal `qubesd` start by synchronous `createWithFlags` + `create_xs_entries`).
   - **R4 (newly started running VM reports `mem=0`, `cputime=0` during TTL):** `qubes/app.py:507-509` returns the pre-start cached snapshot for up to `stats_interval` seconds (`T4`).
   - **R5 (`admin.vm.Stats` halted-VM contract & `stats_interval <= 0`):** Halted `only_vm` no longer raises `QubesVMNotRunningError` (`T5`), and `stats_interval <= 0` causes `asyncio.sleep(0)` spin and `ZeroDivisionError` at `qubes/app.py:542` (`T7`).
2. **`qubes-linux-utils` PR `#150` (`384788e2375e`) & PR `#157` (`3f04e1ca55a1`) — 1 minor regression lead (`R6`), core safety and packaging verified clean:**
   - **R6 (`qrexec-lib/pack.c:107-109, 131-133`):** `FILECOPY_SKIPPED` exits via `call_error_handler` before verifying `hdr.crc32 == crc32_sum`, masking checksum corruption on copied files when another file in the transfer was skipped (`Case 6`).
   - Symlink-safe overwrite (`unlinkat` + `O_NOFOLLOW`), directory rejection, rename validation, 255-byte `suggest_name`, quota accounting, our merged PR `#157` (`unpack.c:459`), `shlibs` bump (`a896d0b0f4a6`), `register_conflict_handler` export, and `version 4.4.1` (`0c7a6dbaaa09`) all verified clean under `-Wall -Wextra -Werror -fsanitize=address,undefined` and `validator-test`.
3. **`qubes-app-linux-usb-proxy` (`7c09f19ec505`), `qubes-video-companion` (`44f57353dd70`, `8b09035d0386`, `298f0b31c87f`, split packages), `qubes-core-agent-linux` (`3c4885b60551`, `73b8a12310f6`, `a34ff5300ca6`), `qubes-desktop-linux-manager` (`b7bacb060ffe`), `qubes-doc`:** All verified clean with no new security or functional regressions (minor pre-existing `RemoteVM` `AttributeError` noted in `on_device_get_usb` and `on_device_get_webcam`).
4. **Open-PR conflict check (`GITHUB-SNAPSHOT`, 48 open PRs across the 7 active repos):**
   - **1 conflict:** `QubesOS/qubes-app-linux-usb-proxy#65` conflicts with `7c09f19ec505` at `qubesusbproxy/tests.py:1034` (needs rebase).
   - **47 clean:** All 5 `qubes-core-admin` perf PRs (`#1046`, `#1047`, `#1049`, `#1050`, `#1051`), `qubes-app-linux-usb-proxy#66`, `qubes-video-companion#49`, `qubes-linux-utils#156`, `qubes-desktop-linux-manager#365/#366/#368`, and all remaining open PRs apply cleanly with no semantic regressions.

## Deliverables

- Full report: `/srv/qubes-lab/runs/completion-20261212/UPSTREAM-DELTA-20261222/REPORT.md`
- Logs and JSON outputs: `/srv/qubes-lab/runs/completion-20261212/UPSTREAM-DELTA-20261222/logs/`
- Status: `/srv/qubes-lab/runs/completion-20261212/UPSTREAM-DELTA-20261222/STATUS`

## Model Provenance (Verified from Session Transcript)

Session transcript (`PI_SESSION_FILE`) verified: 100% of assistant turns ran on `ai-gateway/gemini/gemini-4-neon` (`xhigh` reasoning), with zero refusal fallbacks and zero subagents spawned. No submitted code or public prose was written (tracker-only internal audit report and scratch test harnesses only).

| Step | Model (from transcript) | Fallback used |
|---|---|---|
| Repo refresh & 3-way commit enumeration | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) | None |
| Line-by-line security & regression code review | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) | None |
| Scratch unit tests & PRE/POST harnesses (Python + C ASan/UBSan) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) | None |
| Open-PR conflict & semantic interaction check | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) | None |
| Internal tracker report (`REPORT.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) | None |
