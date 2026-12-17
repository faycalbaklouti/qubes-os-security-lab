# ENTRY-VMDATA-20261217-ver: Independent Adversarial Verification

Date: 2026-12-17 UTC
Verifier lane: `ENTRY-VMDATA-20261217-ver` (Model: Gemini 4 Neon, `ai-gateway/gemini/gemini-4-neon`, `xhigh` reasoning; 100% of turns, zero refusals or fallbacks)
Finder lane audited: `ENTRY-VMDATA-20261217` (Model: Claude Opus 5.5, `anthropic/claude-opus-5-5`, 340 assistant messages)
Judge-queue items created: **0** (zero new confirmed security findings; non-security submissions are stopped per the 14 Dec decision, and L1 is a duplicate of an existing submission)

## Per-Finding Verdicts

| Finding | Verdict | Evidence tier | Proposed kind:priority | Where it should go | Proof folder / Evidence |
|---|---|---|---|---|---|
| F1 (`qubes.SyncAppMenus` unbounded icon storage in `apps.tempicons`) | **Confirmed, downgraded** (`[bug:mid]` -> `[bug:low]`; partial duplicate of tracker note `DOM0-BOM-07`, adding cross-call persistence, pre-validation icon save, and live proof) | Live bare metal (`perf2bm`, KSM off) + upstream source (`main` `992d022c` / `release4.3` `3667bff4`) | `bug:low` (non-security, availability only) | tracker only (update `DOM0-BOM-07` via a Claude writer lane) | `logs/01-perf2bm-verify.log`, `logs/02-source-and-dup-checks.log`, `scripts/verify_live.sh` |
| L1 (paranoid backup restore leaves `backup-restore-mgmt` tag) | **Confirmed, duplicate** of [QubesOS/qubes-issues#11358](https://github.com/QubesOS/qubes-issues/issues/11358) (with open PRs `#543` and `#1032`) | Source (`main` `5045a7bb` / `fb2b66d8`, `release4.3` `57a4b6c6` / `d092db8b`) + tracker/queue check | `sec:low` (as already filed) | none (duplicate of `#11358`, `#543`, `#1032`) | `logs/02-source-and-dup-checks.log` |
| N1 (`boot-mode.default-user.*` skips `_setter_default_user`) | **Confirmed non-security** (no security boundary crossed; two precision fixes noted below) | Source (`main` `fb2b66d8` / `af105736`) + live shipped `qrexec-client` binary check (`perf2bm`) | `bug:low` (non-security) | tracker only (already dropped in `EXP-U7/covered-clean.md:90`) | `logs/01-perf2bm-verify.log`, `logs/02-source-and-dup-checks.log` |
| Coverage gap in Row 10 (`qubesguidaemon/mic.py` `check_with_netvm`) | **Confirmed non-security** (refutes Row 10's "only affects claiming qube" statement) | Source (`main` `4d8c2519` / `release4.3` `0542143e`) + shipped dom0 `mic.py` (`qubes-gui-daemon-4.3.20-1.fc41`) | `bug:low` (non-security, non-default networked `audiovm`) | tracker only | `logs/01-perf2bm-verify.log`, `logs/02-source-and-dup-checks.log` |

Note on Gemini authorship rule: because this verifier ran on `ai-gateway/gemini/gemini-4-neon`, no user-facing `proof-for-publish/` README, advisory, or patch was authored here. If `DOM0-BOM-07` is updated in the public tracker, a Claude writer lane must write that update from the internal logs in this lane directory.

## Detailed Verification

### F1: `qubes.SyncAppMenus` unbounded dom0 icon storage — Confirmed, downgraded to `[bug:low]` (tracker only; extends `DOM0-BOM-07`)

- **Upstream freshness & code check (`logs/02-source-and-dup-checks.log`):** Verified via `git ls-remote` that `qubes-desktop-linux-common` `main` (`992d022cd39bc4523d67d62d52f2f4374b6ff0e1`) and `release4.3` (`3667bff4eddc3c901ac1b09902b089c0ac712d8d`) match upstream HEADs and have identical `qubesappmenus/receive.py`. Default policy `/etc/qubes/policy.d/90-default.policy:64` is `qubes.SyncAppMenus * @anyvm dom0 allow`.
- **Duplicate check correction:** The finder's duplicate search missed existing tracker entry **`DOM0-BOM-07`** in `/srv/qubes-lab/tracker/audit/tcb/dom0-bom-remaining-tcb.md:40,207-210` (cited by `EXP-U7/covered-clean.md:29`), which already documented `qubes.SyncAppMenus` (`@anyvm dom0 allow`), `appmenus_line_count = 100000`, and `2048x2048` PNG writes under `~/.local/share/qubes-appmenus/<vm>/` as Tier 2 non-QSB hardening. No upstream GitHub issue or PR covers this (verified via anonymous GitHub search in `logs/02-source-and-dup-checks.log`).
- **New observations beyond `DOM0-BOM-07` (verified in source and live):**
  1. `receive.py:359-371` unlinks removed `.desktop` templates from `apps.templates/` but never deletes orphaned `.png` icons from `apps.tempicons/`, so capping entries per call (as `DOM0-BOM-07`'s suggested fix proposed) is insufficient; repeated small calls accumulate indefinitely across calls and reboots.
  2. `receive.py:333-357` fetches and writes the PNG before `create_template()` checks `required_fields` (`Name`), so 1-line `Icon=`-only entries store 16.8 MB PNGs without leaving a `.desktop` template.
  3. When `menu-items` is unset (e.g., TemplateVM, StandaloneVM, or an unwhitelisted AppVM), `qubesappmenus/__init__.py:566-580` (`appicons_create`) tints every PNG in `apps.tempicons/` into `apps.icons/`, roughly doubling disk usage (~33.3 MB per icon).
- **Independent live reproduction (`logs/01-perf2bm-verify.log`, bare-metal `perf2bm`, `boot_id e9a577f1-113b-43c8-89f9-a1968ce39ff8`, KSM off, `qubes-desktop-linux-common-4.3.1-1.fc41`, `python3-qubesimgconverter-4.3.19-1.fc41`):**
  - Throwaway AppVM `e2e-vmdata-ver` (`debian-13-xfce`, `netvm=none`) answered `qubes.GetImageRGBA` with random `2048x2048` RGBA pixels.
  - Call 1 (`ver1` with `Name=`+`Icon=`, `ver2` with `Icon=` only): `call1-rc=0` in `1.410 s`; `apps.tempicons` stored `33,594,425 B` (`ver1.png` 16,797,213 B + `ver2.png` 16,797,212 B, both `PNG image data, 2048 x 2048, 8-bit/color RGBA`), while `apps.templates` stored only `ver1.desktop`.
  - Call 2 (`ver3` with `Icon=` only; `ver1`/`ver2` omitted): `call2-rc=0` in `0.748 s`; `apps.templates` dropped to `0 B` (`ver1.desktop` deleted), while `apps.tempicons` retained all 3 PNGs (`50,391,641 B`).
  - Call 3 (`menu-items` unset, `ver4` with `Icon=` only): `call3-rc=0` in `7.348 s`; `apps.tempicons` grew to `67,188,872 B` (4 PNGs) and `apps.icons` tinted all 4 orphaned PNGs to `66,444,740 B` (~16.5 MB each, ~133.6 MB combined).
  - Full disk exhaustion was not run. `qvm-remove -f e2e-vmdata-ver` removed the qube and its appmenus directory cleanly (`dom0` root free space restored from `15,727,394,816 B` back to `15,861,321,728 B`, vs `15,862,263,808 B` before).
- **Threat-model & priority verdict:** Availability-only DoS (no confidentiality or integrity break: `qubes/app.py:1573` writes `qubes.xml` via atomic `replace_file` and `qrexec-policy-daemon` enforces policy in memory). Per `EXP-RULES.md`, DoS-only findings are non-security. Downgraded from `[bug:mid]` to `[bug:low]` for consistency with earlier guest-to-dom0 availability bugs (`EXP-U7-01`, `EXP-U5-03`, `EXP-U1b-03`). Under the 14 Dec decision, tracker only (update `DOM0-BOM-07`).

### L1: Paranoid backup restore leaves `backup-restore-mgmt` — Confirmed duplicate

- Verified in `qubes-core-admin-client` `main` (`5045a7bb`) / `release4.3` (`57a4b6c6`) (`restore.py:2186-2200`, `dispvm.py:163-168,251-268`), `qubes-core-admin` `main` (`fb2b66d8`) / `release4.3` (`d092db8b`) (`ext/backup_restore.py:33-40`, `ext/admin.py:53`), `/srv/qubes-lab/tracker/docs/submissions.md`, and `JUDGE-QUEUE`.
- Exact duplicate of our open issue `https://github.com/QubesOS/qubes-issues/issues/11358` (`[sec:low]`) and companion open PRs `QubesOS/qubes-core-admin-client#543` and `QubesOS/qubes-core-admin#1032`. No new queue item.

### N1: `boot-mode.default-user.*` skips `_setter_default_user` — Confirmed non-security

- Verified in `qubes-core-admin` (`misc.py:69`, `core_features.py:138-178`, `qubesvm.py:132-144,2295-2325,2364-2373,2604-2611,2824-2837,3320`) and `qubes-core-qrexec` (`qrexec-client.c:188-260`, `qrexec-daemon.c:661-680,1742-1743`). Also already recorded and dropped in `EXP-U7/covered-clean.md:90`.
- **Precision corrections to the finder's analysis:**
  1. `qubesvm.py:2317-2325` (`run_service`) and `:2367-2373` (`run`) invoke `qrexec-client` **without `--`** before `"{}:QUBESRPC ..."` / `"{}:{}"` (unlike `start_qrexec_daemon`, which passes `--`). Because `misc.py:69` permits `-`, a leading `-` in `boot-mode.default-user.<mode>` is parsed as an option by `getopt_long()`. Confirmed empirically on shipped `qrexec-client` (`qubes-core-qrexec-dom0-4.3.15-1.fc41`, `logs/01-perf2bm-verify.log`): `-x:QUBESRPC ...` hits `default: usage(argv[0], 0)` (`rc=0`, skipping execution), while `-ltouch /tmp/... :QUBESRPC ...` consumes the final argv element and fails at `if (optind >= argc)` (`qrexec-client.c:258`, `rc=1`, `marker_exists=NO`) without executing `local_cmdline`. No dom0 code execution is possible and no cross-qube boundary is crossed (only affects `qubesd` calls to the compromised template's own qubes).
  2. `core_features.py:165` appends `boot-mode.default-user.*` values into `new_bootmode_names`, accidentally coupling user-name uniqueness with boot-mode display-name uniqueness at `:168` (minor functional bug).

## Coverage Audit of `INVENTORY.md`

Upstream HEAD parity for `qubes-core-admin`, `qubes-core-admin-client`, `qubes-core-admin-linux`, `qubes-desktop-linux-common`, and `qubes-linux-utils` (`main` and `release4.3`) was independently checked via `git ls-remote` (`logs/02-source-and-dup-checks.log`). All 9 newly reviewed rows (4, 7, 10, 12, 14, 28, 29, 42, 44) and the 7 re-read rows (1, 6, 23, 25, 33, 38, 41) plus cited commits (`c62902d2`, `c619222`, `020267d`, `9be48bc`, `ac2b5d1`, `9e0d168`) were spot-checked directly in source:

- **Held cleanly:** Rows 1, 4, 6, 7 (with N1 precision notes), 12 (`sdwdate-gui` `3b69460`: `maintscript` removes legacy `whonix.*` RPCs, `sdwdate-gui-qubes-proxy` calls only configured gateway, `sdwdate_gui_server.py` enforces `MAX_CLIENTS = 64`, 3-command ASCII IPC, and `sanitize_for_richtext`), 14, 25, 28, 29, 33, 38, 41, 42, and 44 (`qvm-copy-from-vm` + setuid `qfile-dom0-unpacker` `chroot()` before `setuid(uid)` + `unpack.c` `O_NOFOLLOW`/`O_EXCL` + `qubes_pure_validate_symbolic_link_v2` depth/escape checks).
- **Coverage gap found in Row 10 (`qubesguidaemon/mic.py`):**
  - Row 10 claimed that every dom0 consumer of `supported-rpc.*` changes only how dom0 treats the claiming qube.
  - In fact, `qubes-gui-daemon` `qubesguidaemon/mic.py:144-146, 179-181` (`main` `4d8c2519`; lines `135-137, 170-172` on `release4.3` `0542143e`, verified shipped in `qubes-gui-daemon-4.3.20-1.fc41` on `perf2bm`) calls `audiovm.features.check_with_netvm("supported-rpc.qubes.AudioInputEnable", False)` and `check_with_netvm("supported-rpc.qubes.AudioInputDisable", False)` instead of `check_with_template(...)` (introduced in commit `c6acd179`).
  - Because `supported_features.py:76-106` lets any AppVM set `supported-rpc.*` on itself via `qubes.FeaturesRequest`, if a user manually configures a non-dom0 `audiovm` with a `netvm` (non-default: default `audiovm` is `dom0`, and shipped Salt states `qvm/sys-audio.sls:21` and `qvm/sys-gui*.sls:32-34` set `netvm: ""`), a compromised `audiovm.netvm` can set `supported-rpc.qubes.AudioInputDisable=1` on itself. Because the legacy `qubes.AudioInput{Enable,Disable}` RPCs are no longer shipped in R4.3, `dom0` fails loudly with `QubesVMError` on attach/detach instead of updating `/audio-input-config/<vm>`.
  - **Verdict:** Genuine functional / defense-in-depth bug (`[bug:low]`, non-security, tracker only — requires non-default networked `audiovm`, fails loudly, and grants `netvm` no microphone access).

## Lab Use and Cleanup

- `aws3`, `aws4`, and `e2e1` timed out on SSH (unreachable, matching the finder's note); `dom0` mux proxy script was absent on `aws2`.
- Bare-metal `perf2bm` (`boot_id e9a577f1-113b-43c8-89f9-a1968ce39ff8`, KSM off) was used with one throwaway AppVM `e2e-vmdata-ver` (`netvm=none`), no package swap, no qubesd restart, no policy change, and no `/root/e2e/LOCK` acquired. START/END lines were appended to `/root/e2e/SWAP.log`.
- Verified cleaned up: `e2e-vmdata-ver` removed (`qube left: 0`), appmenus directory removed, `/root/e2e/ENTRY-VMDATA-20261217-ver` deleted, dom0 free space restored.

## Models Used

| Step | Model |
|---|---|
| Source review, commit freshness, duplicate search, coverage spot-check | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, `xhigh`) |
| Live bare-metal verification (`perf2bm`) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, `xhigh`) |
| Verdicts and `SUMMARY.md` (internal verification record only) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, `xhigh`) |

No subagents were started. Zero refusal fallbacks occurred.
