# SUMMARY: ENTRY-ADMINAPI-20261217

The Admin API calls that non-dom0 qubes can make under the R4.3 and main defaults were listed from the policy files and the code, matched against this audit's earlier records, and every handler without a line-by-line review was read on both branches. One lead came out with a live decisive observation: a GUI domain in a limited mode (`admin-global-permissions` lowered to `ro`, or removed) can still assign dom0's PCI devices to the qubes it displays, because the Salt formula grants `admin-local-rwx` in every mode (L1, `sec:low` proposed). Nothing else crossed a boundary. Nothing was queued, posted or pushed; the verifier lane ENTRY-ADMINAPI-20261217-ver decides what is confirmed.

## Counts

| | Number |
|---|---|
| Entry points in `INVENTORY.md` (97 handlers on main, 96 on release4.3, plus 12 extension and dom0 script rows) | 109 |
| Rows with an earlier line-by-line review (EXP-U23, EXP-U7, EXP-U2, EXP-U36, #11323, EXP-U23-03) | 52 |
| Rows with only a partial earlier review (one check or one flag: EXP-U23 non-dom0 refusals, FW44) | 5 |
| Rows reviewed for the first time in this lane | 55 |
| Earlier-reviewed rows re-read in this lane for main's changes | 49 |
| Rows not reviewed now, with the reason in the row | 5 (`internal.SuspendPre/Post`: no qube reaches them; `ext/audio.py`, the `admin.vm.Console` script, the qrexec daemon's `@dispvm` path: unchanged since their earlier review) |
| Leads | 2: L1 (live, open for the verifier), L2 (closed as by design, maintainers' answer on qubes-issues#11414) |
| Findings (confirmed) | 0; L1 waits for the second-family verifier |
| Non-security observations | 2 (O2, O3), tracker notes at most |

## What was checked

- **Callers and grants.** Default policy files and Salt states on both branches. The default GUI domain has full control by design (`rwx` pillar; marmarek on qubes-issues#11323). `sys-audio` has 16 read-only lines. The paranoid-restore disposable has `85-admin-backup-restore.policy`; main adds `CreateInPool.*` there (1b1e456b). Every qube reaches the three misc calls. Management disposables get no `admin.*` grant. No other default policy file grants `admin.*` calls.
- **Earlier evidence.** EXP-U23's line table covers 4.3.53; its 13,631-call sweep was counted as a sweep, not a review. EXP-U7 covers the misc API and the import script, EXP-U2 the device protocol, EXP-U36 main's new deferred-template and prohibited lists, and FW44 one payload flag.
- **The main decorator rewrite (0843cf91).** For all 96 methods that both branches have, main's `dest_adminvm`/`wants_arg`/`wants_payload` flags equal or tighten release4.3's in-body checks (`logs/analysis/decorator-flag-compare.txt`). The only meaningful tightening, firewall and notes empty payloads, is FW44's (our qubes-core-admin#1019). Main now returns `PermissionDenied` and `ProtocolError` text to callers; every reason string is static or echoes the caller's own input.
- **Untrusted-caller paths read in full on main.** `_vm_create` with the new restore `CreateInPool` grant (pool choice among existing pools only); firewall rule parsing (typed and safe-set options, no comment or expiry text to the net qube); `ImportBegin`/`ImportEnd` and the dom0 import script; misc API and `features-request` handlers; `admin.Events`, `admin.vm.List` and `admin.vm.Stats` filters (main's new Stats filter works); every volume, tag, feature, property, lifecycle, firewall, notes, backup and device handler.
- **Live check of L1** on bare-metal perf2bm (KSM off). It used the installed formula's own macro and throwaway qubes, with the decisive call made from the GUI qube through qrexec; everything was restored and verified (`FINDINGS.md`, `logs/l1-perf2bm/`).

## Environments

- aws3, aws4 and e2e1 timed out on ssh from aws2, and aws3/aws4 did not resolve from the lab host either. The main nested lab on aws was down (`/srv/qubes-lab/vm/hvc1.lock` missing, `ssh dom0` proxy script missing). So no private nested lab could be booted.
- perf2bm (bare metal, Qubes OS 4.3.2, boot_id `e9a577f1-113b-43c8-89f9-a1968ce39ff8`) served for the L1 run under `/root/e2e/LOCK`: two throwaway `e2e-entryadm-*` qubes, policy lines only for the throwaway name, a device assigned to a halted qube that never started. START/END are in `/root/e2e/SWAP.log`, and cleanup was verified twice (`rpm -V` and sha256 identical, 0 leftover qubes, lock free).
- perf3bm was used read-only, for the shipped policy routing (boot_id `7824a2b8-eb42-41a8-83e8-a7c58072aefd`).
- Lab resources left behind: none.

## Outputs (lane dir `R/ENTRY-ADMINAPI-20261217/` on aws)

- `INVENTORY.md`: one row per entry point, with callers, `file:line` on both branches, earlier evidence and a verdict.
- `FINDINGS.md`: L1 with its four grounds, tier, decisive log lines and duplicate search; L2 (closed), O2, O3.
- `logs/l1-perf2bm/`: `l1-check.sh`, `l1-check.log`, `assign-payload.txt`, `rpmV-before.txt`, `rpmV-after.txt`, `sha256-after.txt`.
- `logs/analysis/`: `decorator-flag-compare.txt`, `handler-diffs-43-vs-main.txt`, `ext-diffs-43-vs-main.txt`.
- `logs/raw/`: policy and Salt dumps (`pol.out`, `gen.out`, `gui.out`, `sg.out`), method list (`m.out`, `../methods.json`), evidence grep (`ev.out`, `../evidence-hits.json`), lane-record reads (`lanes.out`, `cc.out`, `cc2.out`, `dup.out`), shipped policy on perf3bm (`perf3bm-policy.log`), GitHub searches (`gh-search.json`).
- `logs/decorator-0843cf91.diff`, `logs/reboot-56b3b941.diff`, `logs/core-src.tgz` (the API and extension sources read, both branches), `src/` (`git archive` exports, `src/HEADS.txt`).
- `scripts/`: every script this lane ran on the lab host and perf2bm.
- No `proof-for-publish/` folder and no JUDGE-QUEUE item: the brief says to queue nothing. No text meant for posting was written, so `style-check` was not run.

## For the verifier

1. L1: re-run `logs/l1-perf2bm/l1-check.sh` on a scratch 4.3.2 dom0. Better still, run it with a formula-built `sys-gui` and the pillar key set to `ro` or removed, which this lane could not do without a private lab. Then decide whether marmarek's limited-mode statement on #11323 makes this a new boundary (retraction 19's condition for reopening) or the "manual configuration" case he set aside.
2. O3 is only read from source; a unit test (USB `Assign` with options, then `get_assigned_devices()`) would settle it.

## Model record

| Step | Model | Source |
|---|---|---|
| Inventory, policy reading, evidence search, decorator comparison, handler reviews | `anthropic/claude-opus-5-5` | this session's transcript: 89 assistant messages, 19:02-20:08 UTC, all on that model |
| L1 test script, live run on perf2bm, cleanup checks | `anthropic/claude-opus-5-5` | same |
| L2 and O2/O3 analysis, duplicate searches | `anthropic/claude-opus-5-5` | same |
| INVENTORY.md, FINDINGS.md, SUMMARY.md | `anthropic/claude-opus-5-5` | same |

No refusal fallback answered any turn (`out.jsonl` in the lane scratch dir shows only `anthropic/claude-opus-5-5`). No subagent was started. Fable was unavailable at the lane start (`family.note`), so the lane ran on Claude Opus 5.5.

skills loaded: clear-human-communication, qubes-code-quality, qubes-description-quality (headers read) 2026-12-17T19:02Z
