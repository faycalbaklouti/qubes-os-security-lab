# Retracted: tag and duplicate-IP escalation through a paranoid backup restore (qubes-issues#11317)

**Retracted. This tag and duplicate-IP chain through a malicious backup was not demonstrated without help from the lab.** The original report contained real observations of forged tags and of a duplicate IP address that overwrites firewall rules. But the lab staged the privileges after the restore by hand. The start-blocking tag of the child qube was also removed by hand in dom0, before that qube could overwrite the firewall entry. These are separate, bounded effects. No actual malicious archive passed through a real `qvm-backup-restore --paranoid-mode` and produced a child qube that could start.

The page moved here on 12 December 2026 from `advisories/01-in-qubes-threat-model-qsb/03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md`, so that the ranked advisory folders list only active reports. The [retracted pages index](README.md) lists the others. The [bounded note](../../verification/maintainer-triage/11317-bounded-restore-observation.md) has the limited observation from Trace 14, a safe self-check and the exact proof that is missing.

This retraction covers only that chain. A different issue with untrusted backups restored in paranoid mode, [qubes-issues#11412](https://github.com/QubesOS/qubes-issues/issues/11412), was later shown live. The [paranoid-restore report in folder 02][m02] describes it, together with the upstream issues and pull requests for the narrower defects below.

The named-disposable firewall issue [qubes-issues#11318](https://github.com/QubesOS/qubes-issues/issues/11318) and the expired-firewall issue [qubes-issues#11319](https://github.com/QubesOS/qubes-issues/issues/11319) have different, independent live effects. Don't conflate them with this assisted backup chain.

## Withdrawn patches: do not apply them

| Patch | State |
|---|---|
| [core-admin patch 03][patch03] | Withdrawn. |
| [admin-client patch 04][patch04] | Withdrawn. |
| A newer, narrower scratch version 2 of the restore-tag patch | Failed its second hostile review. Cleanup errors can be reported as command success. A restore disposable that was cleaned up automatically and has vanished can skip finalization. |

[WITHDRAWN.md](../../patches/WITHDRAWN.md) gives the full reasons for the old patches and preserves their original hashes.

## What still holds: three narrower source defects

Retracting the unassisted chain does not clear the source code. Three narrower defects remain in the upstream source. They were read in qubes-core-admin at commit `afb1946` and in qubes-core-admin-client at commit `5b0fa85`:

1. Two restored settings are not filtered. `85-admin-backup-restore.policy:18,21` and `finalize_tags()` do not block or strip two settings when they are set explicitly on a restored qube during the restore. They are the tag `backup-restore-mgmt` and the feature `tag-created-vm-with`. `dispvm.py` itself never adds them to benign restored qubes. `finalize_tags()` is at `qubesadmin/backup/dispvm.py:251-268`.
2. Protected tags are not checked. `AdminExtension.on_tag_add()` stamps `tag-created-vm-with` tokens onto new qubes. It does not check `PROTECTED_TAG_PREFIXES` first. The code is at `qubes/ext/admin.py:212-220`.
3. Duplicate IP addresses are allowed. `NetVMMixin.ip` accepts a duplicate address (`clone=True`). The duplicate then overwrites `/qubes-firewall/<ip>/` in `sys-firewall`. The code is at `qubes/vm/mix/net.py:133-145, 503-523`.

## Patches for the narrower defects

Four split patches supersede the withdrawn bundles and the failed version 2. Each exists for `main` and for `release4.3`:

- [`11317a-qubes-core-admin-tag-created-vm-with-main.patch`](../../patches/verified/core-python/11317a-qubes-core-admin-tag-created-vm-with-main.patch) ([`r43`](../../patches/verified/core-python/11317a-qubes-core-admin-tag-created-vm-with-r43.patch))
- [`11317b-qubes-core-admin-client-paranoid-restore-main.patch`](../../patches/verified/core-python/11317b-qubes-core-admin-client-paranoid-restore-main.patch) ([`r43`](../../patches/verified/core-python/11317b-qubes-core-admin-client-paranoid-restore-r43.patch))
- [`11317c-qubes-core-admin-duplicate-ip-firewall-main.patch`](../../patches/verified/core-python/11317c-qubes-core-admin-duplicate-ip-firewall-main.patch) ([`r43`](../../patches/verified/core-python/11317c-qubes-core-admin-duplicate-ip-firewall-r43.patch))
- [`11317d-qubes-core-admin-client-clone-skip-ip-main.patch`](../../patches/verified/core-python/11317d-qubes-core-admin-client-clone-skip-ip-main.patch) ([`r43`](../../patches/verified/core-python/11317d-qubes-core-admin-client-clone-skip-ip-r43.patch))

| Check | Result |
|---|---|
| Hostile review | The blockers raised against earlier versions are resolved. |
| Archive test | Run with a real backup archive in format v4 with `scrypt`. |
| Live test | `11317a` to `11317d` were verified live in dom0 ([Trace 31][trace31]). |

`11317c` and `11317d` must be applied together, as the [patch index](../../patches/verified/core-python/README.md) says. The patch index also has the test logs. The claim of an unassisted chain stays retracted.

## Code execution: what was checked

The tests showed no code execution. The proof covers this report together with other bugs in the same Python code of dom0: in `qubesd`, the disposable firewall, backup restore, `qmemman` and the app icons. They live in Python 3 logic and in XML and tag state. On the tested Python paths they perform no native memory writes and don't hijack the instruction pointer. The analysis classifies them as Class A2: memory-safe Python 3, Admin API and Pillow PNG logic. It observed `PC_CONTROLLED = 0` on the tested paths and `0` command executions, before and after the fixes.

<details>
<summary>How the code-execution checks were run</summary>

`py_ast_boundary_check.py` ran across all 14 primary modules (`11,532` LOC) and 16 companion modules (`12,300` LOC). It confirms:

- `0` `ctypes` pointer writes
- `0` uses of `eval`, `exec` or `compile`
- `0` uses of `pickle` or `marshal`
- `0` calls with `shell=True` that interpolate guest data

[Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) covers the unusual mechanisms `M10` and `M11`. In its tests, the Jinja2 environment of `qubesd` (`autoescape=True`) rendered a template expression as plain text, so the injection attempt (SSTI) had no effect. The `lxml` parsers that were tested loaded no external entity (`XXE`). `appicons_create` rejected symlinks to `.bashrc` and to `/proc/self/mem`.

`13/13` adversarial `pytest` suites pass with `0` command executions and `PC_CONTROLLED = 0`, before and after the fixes.

A [further proof](../../verification/pc-control-proofs/proofs/lane-24-chain-windows-qwt-and-restore-wyng.md) chains the restore of `qubes-issues#11317` into `appicons_create` of `qubes-issues#11324` ([Trace 47](../../traces/47-multi-step-cross-boundary-pc-chain-proofs.txt)). Even when the chain aims at `.bashrc` or `.desktop` paths, Pillow stops it. `Image.open()` followed by `save(..., 'PNG')` rejects scripts and emits `PNG` pixel data, so dom0 stays at `PC_CONTROLLED = 0`. The patches also block stage 1 and stage 2 independently.

</details>

The [proof notes](../../verification/pc-control-proofs/proofs/lane-13-core-admin-restore-dispvm.md) come with a [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-13-core-admin-restore-dispvm.json). The [proof index](../../verification/pc-control-proofs/README.md) has the matrix of unusual mechanisms `M1` to `M12`. [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt) is the recorded run.

To run the proof from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/tests/run_test.py
```

[patch03]: ../../patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch
[patch04]: ../../patches/third-pass/04-qubes-core-admin-client-paranoid-restore-and-qvm-template.patch
[trace31]: ../../traces/31-live-admin-restore-appicons-11317-11324-pre-and-post-fix.txt
[m02]: ../02-outside-threat-model-worth-fixing/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md

Models used: finding and verification by one Claude model and one Gemini model, one as hunter and one as verifier. The [third-pass ledger](../../verification/adversarial-review/08-third-pass-deep-hunt-ledger.md) records this pairing, with Claude Fable 5.2 or Opus 5.5 on one side and Gemini 4 Carbon or 4 Neon on the other. The ledger does not record which model did which step. Text by Claude Fable 5.2, with edits by Claude Opus 5.5.
