# QubesOS/qubes-core-admin#1032: only dom0 can change `backup-restore-*` tags

Live test of the revised commit, 14 Dec 2026.

**Result: the commit stops a qube from giving out the restore tags, and one kind of backup now fails to restore in paranoid mode.** With the signed package, a paranoid restore of a backup whose qube carries `backup-restore-mgmt` left that tag on the restored qube, which could then list all qubes and create one. With the commit qubesd refuses the tag, so the restored qube has no such rights. That restore then stops with an error, because the client doesn't skip these tags yet. A paranoid restore of an ordinary backup still completes.

| | Signed 4.3.55-1 | With the commit | Signed 4.3.55-1 again |
|---|---|---|---|
| A qube tagged `backup-restore-mgmt` adds `backup-restore-mgmt` or `backup-restore-storage` to a qube that is being restored | exit 0, tag set | refused, tag not set | exit 0, tag set |
| The same qube adds the tags `work` and `backup` | exit 0 | exit 0 | exit 0 |
| Paranoid restore, started in dom0, of a backup whose qube carries `backup-restore-mgmt` | exit 0, the restored qube has the tag | exit 1, the restored qube exists without the tag | exit 0, the restored qube has the tag |
| What that restored qube can do through the Admin API | lists all qubes | `qvm-ls` fails, creating a qube fails | lists all qubes, creates a qube |
| Paranoid restore, started in dom0, of a backup whose qube has only the tag `work` | not run | exit 0, `work` restored, no restore tag | not run |

Evidence tier: live, one nested Qubes OS 4.3.2 system (Xen in KVM, KSM on in the host and off in dom0). This is a functional test and nothing here rests on timing. It was not run on real hardware.

## Who is affected

The restore disposable of `qvm-backup-restore --paranoid-mode` parses a backup the user doesn't trust. The shipped policy lets it set tags on the qubes it restores. A crafted backup only needs to list `backup-restore-mgmt` among a qube's tags. The tag stays after the restore, and it selects the rights of `85-admin-backup-restore.policy`. The run above shows two of them for the restored qube: it listed every qube of the system and created a new one.

## Check it yourself

Run this in dom0. The two qubes are new, and their template needs the `qvm-tags` tool, which the default templates have.

```
qvm-create --class AppVM --label red --prop netvm= restore-helper
qvm-create --class AppVM --label red --prop netvm= restore-target
qvm-tags restore-helper add backup-restore-mgmt
qvm-tags restore-target add backup-restore-in-progress
qvm-start restore-helper
qvm-run -p restore-helper 'qvm-tags restore-target add backup-restore-mgmt; echo exit=$?'
qvm-tags restore-target list
qvm-kill restore-helper
qvm-remove -f restore-helper restore-target
```

On an affected system the call prints `exit=0` and the list shows `backup-restore-mgmt`. With the commit it prints `exit=1` and the tag is not set.

## What was tested

The commit is `Let only dom0 change backup-restore-* tags` on qubes-core-admin `main` 54618967, tree `a9842ffcd18a276c3b8606cc6e85fb6a8835e157`. Both forms of it are in `patch/`.

The patched package is the 4.3 branch (version 4.3.55) plus the commit, built with `rpmbuild` from the spec file of the repository in a Fedora 41 container. It was built from an earlier form of the commit whose test differs by one comment line. The changed line of `qubes/ext/admin.py` is the same (`checks/build-rpm.log`).

The signed package is `qubes-core-dom0` 4.3.55-1 from the Qubes `current-testing` repository, and `rpm -K` reports its signature as OK. The system's own package is 4.3.53-1 from `current`. The test put it back at the end.

The system is Qubes OS 4.3.2 with Xen 4.19.6-7, dom0 kernel 6.18.66-2 and `qubes-core-admin-client` 4.3.36-1. The restore disposable comes from `default-mgmt-dvm` on the Fedora 44 template.

The scripts are `scripts/s1032.sh` and `scripts/s1032n.sh`. Part A makes tag calls from a qube that carries `backup-restore-mgmt`, as the restore disposable does. Part B backs up a qube that carries `backup-restore-mgmt` and the tag `work`, removes it and restores it with `--paranoid-mode` from dom0. Part C starts the restored qube and lets it call the Admin API. The second script does the same restore for a qube that has only the tag `work`.

| Name in the logs | Role |
|---|---|
| `test-mgmt` | a qube tagged `backup-restore-mgmt`, like the restore disposable |
| `test-tgt` | a qube tagged `backup-restore-in-progress`, like a qube that is being restored |
| `test-src`, `test-src2` | the qubes that are backed up, removed and restored |
| `test-store` | the qube that holds the backup |
| `test-made` | the qube the restored qube creates |
| `disp-backup-restore` | the restore disposable |

## Why the restore of the tagged backup stops

qubesd refuses the tag, as intended. The client then tests whether the tag is there anyway, and the restore policy has no rule for that call (`logs/run1/s1032-patched.journal-tag-calls.txt`):

```
qrexec: admin.vm.tag.Set+backup-restore-mgmt: disp-backup-restore -> test-src: allowed to dom0
qubesd: WARNING: permission denied for call b'admin.vm.tag.Set'+b'backup-restore-mgmt' (b'disp-backup-restore' -> b'test-src') with payload of 0 bytes
qrexec: admin.vm.tag.Get+backup-restore-mgmt: disp-backup-restore -> test-src: denied: no matching rule found
qvm-backup-restore: error: Service call error: Request refused
```

The client already skips the four tag prefixes that qubesd protects today, so it never reaches this point for them. It needs to skip `backup-restore-` as well. Until then such a backup restores only without paranoid mode, or with that qube left out.

## Must keep working

These results are with the patched package.

| Behaviour | Result |
|---|---|
| A qube other than dom0 adds ordinary tags (`work`, `backup`) | pass, exit 0 |
| `qvm-backup-restore --paranoid-mode` from dom0 for an ordinary backup. dom0 tags the disposable and the qube that holds the backup, and qubesd tags the new qube itself | pass. Restore exit 0, the tag `work` is restored, and the restored qube has no restore tag. |
| The restored qube has no restore rights | pass, `qvm-ls` in it fails |
| The repository's tests and lint (`checks/`) | The new test fails without the change and passes with it. 1073 tests pass against 1072 on `main`, with the same 50 failing or erroring test ids on both, which are storage and pool tests the container can't run. pylint, mypy and black are clean. |

## Not covered

- Real hardware.
- A paranoid restore started from a qube other than dom0. With the commit qubesd refuses that qube's tag calls. Under the default policy of the test system such a qube was already refused the three calls it needs first (`logs/run1/s1032-stock.log`, part D). A GUI domain with its own policy was not set up.
- `main` itself was not run live, because it needs a 4.4 dom0. The unit test and the repository's CI commands ran on `main`.
- After the ordinary restore the qube that holds the backup still carried `backup-restore-storage`. The 4.3.36 client never removes it. The client's `main` branch does.
- `logs/run1/s1032-reverted-not-used.log` is the first attempt at the third arm. Its restore stopped with "No such domain: 'disp-backup-restore'" before it reached a tag, so the second run repeats that arm.

## Files

- `patch/` has the commit on `main` and the same change on the 4.3 branch.
- `logs/run1/` has the arms with the signed and the patched package, and the package swaps with file hashes.
- `logs/run2/` has the signed package again and the ordinary restore with the patched package.
- `checks/` has the package build, the three unit-test arms and the CI results for `main` and for the commit's tree.
- `scripts/` has every script used.

The qubes were throwaway qubes on a shared test system. In the copies here their names start with `test-`, and the names of the build machine and of the working directory are replaced. Nothing else in the logs and scripts is changed.

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2, patch by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2.

Written with AI assistance.
