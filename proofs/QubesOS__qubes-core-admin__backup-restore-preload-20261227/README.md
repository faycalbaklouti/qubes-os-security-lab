# Backup restore preloads disposables before the restore finishes (QubesOS/qubes-issues#11485)

A backup restore can start a preloaded disposable from a qube whose volumes are still being restored, as the normal restore on Qubes OS 4.3.2 showed. In paranoid mode, an untrusted backup runs a restore disposable that can set `preload-dispvm-max` on a qube tagged `backup-restore-in-progress`, and qubesd then starts a disposable from that qube. In a normal restore, the client sets `preload-dispvm-max` before `netvm` and the volume data are restored, so an offline disposable template starts a disposable on the host default netvm instead of staying offline. Both break the restore isolation that keeps restored qubes halted until the restore finishes and the user reviews them.

The fix is split across two pull requests. QubesOS/qubes-core-admin-client#577 defers restoring `preload-dispvm-max` until after the VM data, skips it in verify-only mode and for dom0, and skips the runtime preload features. QubesOS/qubes-core-admin#1068 denies the two preload features in the restore policy and skips preloading in `dvmtemplate.py` while the qube carries `backup-restore-in-progress`.

## Repositories and commits

### QubesOS/qubes-core-admin-client

| Field | Value |
|---|---|
| Base | `e25f8150ed9631953c43d79fd1939bcd8ce3d510` |
| Commit 1 | `67711d438012700ab08b11611c262c4800dc9d87` backup: defer preload restore until after VM data |
| Commit 2 | `0181e37577c607c90dbce8634d307abb8cc90364` tests: cover deferred preload restore |
| Final tree | `30daf2fe65884a0ac094dac0bfc97a2a17095a8b` |

### QubesOS/qubes-core-admin

| Field | Value |
|---|---|
| Base | `8e45f31d198d5e70a991e77ab38395ea60424ada` |
| Commit 1 | `0921b300279b336c0a6b8f1cb85456c08b22d13a` backup: do not preload disposables during restore |
| Commit 2 | `ff2cc31cee1f920ae4b3cd33b6b570ddd995af31` tests: cover preload skipped during backup restore |
| Final tree | `f61e14bdd4a509a1c9ca0a7e33c6c344906528ab` |

Signing the commits preserves these exact tree hashes: `30daf2fe65884a0ac094dac0bfc97a2a17095a8b` and `f61e14bdd4a509a1c9ca0a7e33c6c344906528ab`. Commit 1 in each repository touches no test files, and all tests are in Commit 2.

## Live Qubes OS 4.3.2 verification

The run used Qubes OS 4.3.2 dom0 with these packages installed:

```text
qubes-core-dom0-4.3.51-1.fc41.noarch
qubes-core-admin-client-4.3.35-1.fc41.noarch
python3-qubesadmin-4.3.35-1.fc41.noarch
```

The fix files were overlaid into dom0 and `qubesd` restarted, without rebuilding RPMs.

| Check | Result |
|---|---|
| Kernel samepage merging in dom0 | off (`DOM0_KSM=0`), so memory accounting is unaffected |
| Before: restore of an offline disposable template | `disp8982` was Transient on `test-net` |
| After: restore of an offline disposable template | `disp3842` was listed as Halted, netvm `''` |
| After: tag guard | no disposable while tagged |
| After: live dom0 policy evaluation | denies `preload-dispvm-max` at policy line 16 and stops there |
| After: offline policy evaluation | denies both `preload-dispvm-max` and `preload-dispvm-delay` |
| Normal-use regression check | preloading worked after the tag was removed |
| Rollback check | `RPM_V_CLI=0`, `RPM_V_DOM0=0`, `TA_QUBES=0`, `TA_TMP=0` |

The live log is `live-qubes-4.3.2.log`. Its cleanup block reports no changed files for either package. Qube names in the published log are role names that match the issue and pull request traces.

## Unit, lint and type checks

- `qubesadmin/tests/backup`: 53 tests, OK (skipped=20). With the new tests on the base, 3 failed and 1 errored. `pylint` 10.00/10.
- `qubes/tests/vm/mix/dvmtemplate.py`: 16 passed. With the new tests on the base, 2 failed and 14 passed. `qubes/tests/vm/dispvm.py`: 36 passed. `qubes/tests/backup.py`: 11 passed.
- `mypy` on `qubes`: 0 errors in the changed file, 3 pre-existing errors elsewhere. `black -l80 --check`: passed. `pylint`: 10.00/10.

## Not covered

- A full paranoid-mode restore workflow with a backup disposable VM. That path was checked through policy evaluation and the `dvmtemplate.py` tag guard rather than a full paranoid-mode backup VM.
- The pre-existing `DispVM.start()` and `QubesVM.cancel_start()` leak is separate and not touched here.
- A live RPM build of the patched packages. The fix files were overlaid into dom0 and `qubesd` restarted.

## Files

```text
0001-backup-defer-preload-restore-until-after-VM-data.patch
0002-tests-cover-deferred-preload-restore.patch
0001-backup-do-not-preload-disposables-during-restore.patch
0002-tests-cover-preload-skipped-during-backup-restore.patch
live-qubes-4.3.2.log
review-r3-gemini-neon.md
review-admin-r4-gemini-neon.md
review-prose-gemini-neon.md
```

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery | Gemini 4 Carbon |
| Adversarial QSB triage | Gemini 4 Neon |
| Fix and test code, both repositories | Claude Sonnet 5.6 |
| Independent code reviews (rounds 1 to 4) | Gemini 4 Neon |
| Issue, PR and proof prose | Claude Sonnet 5.6 |
| Prose review | GPT-6.3 Astra, Gemini 4 Neon |
| Live Qubes OS 4.3.2 verification | Automated run on Qubes OS 4.3.2 dom0 (no check by hand) |

</details>

Written with AI assistance: AI models did every step on this page, including the code, tests, verification and text, and no step was done by hand.

