# qubes-core-admin-client#543: restore-only tags removed from restored qubes

PR: https://github.com/QubesOS/qubes-core-admin-client/pull/543, branch `fix/paranoid-restore-strip-mgmt-tags`, rebased on `main` e0746d6:

-  backup: drop restore-only tags from restored qubes
-  tests: remove restore-only tags from a restored qube
/bin/sh: 1: %h: not found

Tree of the final branch: `36c8d59d6852214ecad7e39ea513dfbcc4f01a2f`.

## Security grounds

An attacker who controls a backup can leave a qube restored from it with restore-only Admin API permissions. In a `--paranoid-mode` restore (opt-in, meant for untrusted backups) the restore disposable applies the tags that the backup lists, and `backup-restore-mgmt` grants calls from 85-admin-backup-restore.policy, such as `admin.vm.List` for all qubes, to dom0. Before this change the tag stayed on the restored qube after the restore.

## Live test, built as shipped, bare metal (16 Dec)

Qubes OS 4.3.2 on bare metal, Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, `qubes-core-dom0` 4.3.53, `qubes-core-qrexec-dom0` 4.3.15 (`logs/environment.txt`). `main` packages don't install on R4.3, so the fix was built as RPMs from `release4.3` (v4.3.36) plus the fix commit (it applies unchanged; `rpmb.sh`, hashes in `logs/rpm-sha256.txt`) and compared with the signed stock 4.3.36 RPMs. Signed stock packages were reinstalled at the end, `rpm -V` clean.

Setup (`run543.sh setup`, `logs/live/run543-setup.log`): two throwaway qubes from fedora-44-xfce, "src1", tagged `backup-restore-mgmt` in dom0, and "src2", untagged, backed up together to a storage qube, then removed. The raw logs use throwaway qube names with a lane prefix; this page uses role names. The backup's qubes.xml therefore lists the tag for src1, and the restore code in the restore disposable sets it on the restored qube through `admin.vm.tag.Set`, the call a malicious backup's restore can make. The template of the restore disposable is a clone of fedora-44-xfce with the signed fc44 `qubes-core-admin-client` 4.3.36, `scrypt` and `qubes-rpm-oxide` from yum.qubes-os.org (`logs/live/run543-mktpl.log`); `management_dispvm` pointed at it during the run and was reset to its default afterwards.

Per arm (`logs/live/run543-arms.log`, restore logs `r543-<arm>.log`), as root in dom0:

```
qvm-backup-restore --paranoid-mode --auto-close -p pass -d backup-store /home/user/bk/qubes-backup-2026-12-16T053729
qvm-run -p <restored qube> 'qrexec-client-vm dom0 admin.vm.List'
```

| | stock 4.3.36 | 4.3.36 + fix | stock again |
|---|---|---|---|
| restore | exit 0, `-> Done.` | exit 0, `-> Done.` | exit 0, `-> Done.` |
| tags of restored src1 | `audiovm-dom0 backup-restore-mgmt created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-16` | the same without `backup-restore-mgmt` | as stock |
| `admin.vm.List` from src1 | lists `dom0 class=AdminVM ...` and the other qubes | `Request refused` | as stock |
| tags of restored src2 (no tag in the backup) | `audiovm-dom0 created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-16` | the same | the same |
| `admin.vm.List` from src2 | `Request refused` | `Request refused` | `Request refused` |

All runs leave `backup-restore-storage` on the storage qube, which is not a restored qube and is outside this change; the script removes it between runs.

Earlier attempts the same day did not get to the restore: in a virtualised test system the restore disposable got no GUI session (`qubes.WaitForSession` waited, so its xterm never started), and on this machine the first template lacked `qubes-core-admin-client` (`qvm-backup-restore tool missing in fedora-44-xfce template`).

## Unit tests and CI (16 Dec)

Container: GitLab's `qubesos-ci` image plus the CI jobs' packages (`logs/ci/Containerfile.ci`), as `gitlab-runner`, `ENABLE_SLOW_TESTS=1` (`logs/ci/ci_job.sh`). Three arms (`logs/ci/unit-arms-543.log`): `test_060_finalize_tags` fails on main e0746d6, passes on the branch, fails with the fix commit reverted.

| run | commit | pylint exit | tests run | errors |
|---|---|---|---|---|
| base-e0746d6 | `e0746d6fe3` Merge remote-tracking branch 'origin/pr/549' | 0 | 893 | test_071_validators, test_300_r4_no_space |
| 543-c1 | `ac0a717069` backup: drop restore-only tags from restored qubes | 0 | 893 | test_300_r4_no_space |
| 543-c2 | `88a3c1878b` tests: remove restore-only tags from a restored qube | 0 | 893 | test_071_validators, test_300_r4_no_space |

The CI runs used commits `ac0a717` and `88a3c18`, which have the same trees as the final commits (`482bc9ee`, `36c8d59d`); only the commit messages changed afterwards. `test_300_r4_no_space` needs a tmpfs mount the container does not allow; `test_071_validators` fails intermittently on an Xlib connection reset under xvfb (also on main).

## Not covered

- A restore with a modified restore disposable (the backup carried the tag; the disposable ran the stock client).
- `main` (4.4) itself, which only the unit tests cover.

An earlier record of the posted commit (12 Dec, same scenario) is at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fd4738b4c79bb6e577852dd62aece31ed8cc2d2c/proofs/QubesOS__qubes-core-admin-client__543/README.md. Its "Not covered" line about a backup whose qubes.xml carries the tag was wrong: that is the backup it used.

Written with AI assistance: AI models ran these tests and wrote this page, and nothing on it was checked by hand.

<!-- models: QubesOS/qubes-core-admin-client#543 -->
## Models used for each step of QubesOS/qubes-core-admin-client#543

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Claude Opus 5.5 and Gemini 4 Neon (EXP-U23, shared with QubesOS/qubes-issues#11358, RESUBMIT-ATTRIB) |
| verification | Claude Opus 5.5 (L1-e2e-dom0, 12 Dec live run; second-pass hostile review 30 Nov with Gemini 4 Carbon); Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-client-2, 16 Dec; transcript /srv/lanes/RESUBMIT-V3-core-admin-client-2/out.jsonl on aws2): bare-metal live run of the 4.3.36 backport (stock, fix, stock again), unit test arms and CI jobs |
| code | Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-client-2, 16 Dec; transcript /srv/lanes/RESUBMIT-V3-core-admin-client-2/out.jsonl on aws2): finalize_tags() written again to reuse its tag list (the posted commit 8df821b6 by Claude Opus 5.5 discarded both tags unconditionally), test change and commit split |
| review | Gemini 4 Carbon, Claude Opus 5.5 (earlier reviews and judge JQ2-L1, RESUBMIT-ATTRIB), GPT 6.3 Astra (this lane: plan round 1, patch round 2, shape round 1, prose cut and reader round 1) |
| text | Claude Opus 5.5 (prose_writer.py ran on Claude Opus 5.5 this time), cut by GPT 6.3 Astra in the prose round; lead order, the restored 'shown' ground, trace fold and disclosure sentence by Claude Opus 5.5 (this lane). Earlier bodies: Claude Opus 5.5, replaced |
| kind judgement | SEC-KIND-XFAM cross-family kind review (verdict confirmed [sec:low], R/SEC-KIND-XFAM/final/QubesOS-qubes-core-admin-client-543.json); applied here by Claude Opus 5.5 |
<!-- /models: QubesOS/qubes-core-admin-client#543 -->
