# QubesOS/qubes-core-admin#1000: a disposable keeps the firewall rules of its disposable template after a qubesd restart

Live test of the revised commit, 14 Dec 2026.

**Result: the bug reproduces on Qubes OS 4.3.2, the commit fixes it, and it comes back when the commit is taken out.** A disposable template had the single firewall rule `drop`. With the signed package its disposables had no `firewall.xml`, and after a qubesd restart they listed `accept`. The named one then started with `accept` in its firewall qube, and its pings got out. With the commit they kept `drop`.

| Disposable template with the single rule `drop` | Signed 4.3.55-1 | With the commit | Signed 4.3.55-1 again |
|---|---|---|---|
| `firewall.xml` of the named disposable and of a `qvm-run --dispvm` disposable | none, none | 166 bytes, 166 bytes | none, none |
| `qvm-firewall <disposable> list` for both after a qubesd restart | `accept` | `drop` | `accept` |
| The firewall qube's QubesDB for the named disposable once it starts | `0000 = action=accept` | `0000 = action=drop` | `0000 = action=accept` |
| Ping from the named disposable to the upstream qube, 3 sent | 3 received | 0 received | 3 received |

Evidence tier: live, one nested Qubes OS 4.3.2 system (Xen in KVM, KSM on in the host and off in dom0). This is a functional test and nothing here rests on timing. It was not run on real hardware.

## Check it yourself

Run this in dom0. `work-dvm` and `work-disp` are new qubes, and any template works.

```
qvm-create --class AppVM --template fedora-44-xfce --label red --prop template_for_dispvms=True work-dvm
qvm-firewall work-dvm add action=drop
qvm-firewall work-dvm del --rule-no 0
qvm-create --class DispVM --template work-dvm --label red work-disp
qvm-firewall work-disp list                 # drop
ls /var/lib/qubes/appvms/work-disp/         # no firewall.xml on an affected system
sudo systemctl restart qubesd
qvm-firewall work-disp list                 # accept on an affected system
```

Until the fix is installed, set the rules on the disposable itself, because a rule change on the disposable is saved. Disposables that were created before the fix stay as they are, so set their rules again as well.

## What was tested

The commit is `Save firewall rules cloned from the disposable template` on qubes-core-admin `main` 54618967, tree `f8a23152675d8f26384a7054a3f8053ad809068f`. Both forms of it are in `patch/`.

The patched package is the 4.3 branch (version 4.3.55) plus the change the commit makes to `qubes/vm/dispvm.py`. It was built with `rpmbuild` from the spec file of the repository in a Fedora 41 container. The added lines are the same as in the `main` commit. The test file stayed at its 4.3 version, because its neighbouring tests don't exist on that branch. Against the signed package only that one Python file and one man page differ (`checks/build-rpm.log`).

The signed package is `qubes-core-dom0` 4.3.55-1 from the Qubes `current-testing` repository, and `rpm -K` reports its signature as OK. Its Python files are identical to the `release4.3` branch. The system's own package is 4.3.53-1 from `current`. The test put it back at the end, and `rpm -V` then shows only the usual `/var/run/qubes` line (`logs/run1/package-swaps.txt`).

The system is Qubes OS 4.3.2 with Xen 4.19.6-7, dom0 kernel 6.18.66-2 and `qubes-core-admin-client` 4.3.36-1. The firewall qube runs `qubes-firewall` on the Fedora 44 template with `qubes-core-agent-networking` 4.3.48-1.

The scenario is in `scripts/s1000.sh`. An upstream qube provides network and a firewall qube sits behind it. A disposable template has the single rule `drop`. One named disposable is created from it and one more is started with `qvm-run --dispvm`. The script restarts qubesd, lists the rules of both and starts the named one. Then it reads the QubesDB of the firewall qube and pings the upstream qube from the disposable.

| Name in the logs | Role |
|---|---|
| `test-up`, `test-fw` | upstream qube, firewall qube |
| `test-dvm`, `test-named`, `dispNNNN` | disposable template with the rule `drop`, its named disposable, its `qvm-run --dispvm` disposable |
| `test-dvm0`, `test-named0` | disposable template with the default rules, its named disposable |
| `test-dvmx` | disposable template with a temporary rule |
| `test-ax` | a qube with its own temporary rule (second run) |

## Must keep working

These results are with the patched package, from `logs/run1/s1000-patched.log` unless a row says otherwise.

| Behaviour | Result |
|---|---|
| A disposable template with the default rules has no `firewall.xml`, nor has its named disposable, and pings pass (3 received) | pass |
| The same for a disposable started with `qvm-run --dispvm` | pass in the second run (`logs/run2/s1000x-patched.log`: no `firewall.xml`, rule `accept`). In the first run that disposable did not start, see below. |
| A rule added on a disposable itself is saved (`firewall.xml`, 278 bytes) and enforced (0 received) | pass |
| `qvm-backup` and `qvm-backup-restore` of the named disposable: restore exit 0, `firewall.xml` present, `drop` before and after a qubesd restart | pass. With the signed package again there is no `firewall.xml` and the rule is `accept` after the restart. |
| The repository's tests and lint (`checks/`) | The new test fails without the change and passes with it. 1073 tests pass against 1072 on `main`, with the same 50 failing or erroring test ids on both, which are storage and pool tests the container can't run. pylint, mypy and black are clean. |

## The second run: temporary rules

Saving the cloned rules also arms the timer of an inherited temporary rule (`expire=`). The second run checked what happens when such a disposable is removed before the rule ends. The script is `scripts/s1000x.sh`, and qubesd was not restarted during the check.

| | Signed 4.3.55-1 | With the commit |
|---|---|---|
| A disposable of a template with a temporary rule, removed before the rule ends | nothing logged | at the rule's end qubesd logs `firewall save error` and `Exception in callback Firewall._expire_rules()`, once |
| For comparison: a qube with its own temporary rule, removed before the rule ends | the same two lines | the same two lines |

```
qubesd: ERROR: vm.disp3091: firewall save error: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/disp3091/firewall.xml~co1dhdaw'
qubesd: ERROR: Exception in callback Firewall._expire_rules()
```

So the commit adds no new failure, but it makes an existing one reachable for disposables. qubesd already logs this for any qube that is removed while a temporary rule is pending. The run showed no other effect. The timer is not part of this change.

## Not covered, and what is wrong in the first run's script

- Real hardware.
- What the firewall qube enforces for a disposable that keeps running across the qubesd restart. Its listed rule changes like the rule of the named one. Its traffic was not probed after the restart.
- `main` itself was not run live, because it needs a 4.4 dom0. The unit test and the repository's CI commands ran on `main`.
- Three parts of `scripts/s1000.sh` produce numbers that mean nothing, and nothing above uses them. The line "echo requests that left the firewall qube" always prints 0, because the script never created the nft counter it reads. The count "firewall.xml in the backup" always prints 0, because the file sits inside an encrypted member of the archive. The "side-effect check" restarts qubesd before the temporary rule's end, which drops every timer. The second run replaces that check.
- In the first patched run the `qvm-run --dispvm` disposable of the default-rules template did not start, because the system was short of memory. The second run covers it.
- In the first run with the signed package the backup step used a wrong option. The "signed package again" arm covers it.
- In the "signed package again" arm the journal has a traceback from `qvm-appmenus` for the restored disposable. That traceback has nothing to do with the firewall.

## Files

- `patch/` has the commit on `main` and the same change on the 4.3 branch, which the package uses.
- `logs/run1/` has the three arms and the package swaps with file hashes.
- `logs/run2/` has the second run with the signed and the patched package.
- `checks/` has the package build, the three unit-test arms and the CI results for `main` and for the commit's tree. It also lists the 16 tests that fail when the rules are saved unconditionally.
- `scripts/` has every script used.

The qubes were throwaway qubes on a shared test system. In the copies here their names start with `test-`, and the names of the build machine and of the working directory are replaced. Nothing else in the logs and scripts is changed.

Models used: finding by a model named in the audit's records for QubesOS/qubes-issues#11318, verification by Claude Opus 5.5 and Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2.

Written with AI assistance.

<!-- models: QubesOS/qubes-issues#11318 -->
## Models used for each step of QubesOS/qubes-issues#11318

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon |
| verification | Kimi K3 (first run); Claude Opus 5.5 and Claude Fable 5.2 (14 Dec live run of the PR, proof page) |
| review | Claude Opus 5.5 |
| text | Claude Opus 5.5 (prose_writer.py, writer gate; Fable 5.2 access constrained), two cut-only rounds by GPT 6.3 Astra with GPT 6.3 Astra readers (both clean; round 2 after the [sec:mid] and 'named disposables' change), required-fact restorations and the 'named disposables' change by Claude Opus 5.5 |
<!-- /models: QubesOS/qubes-issues#11318 -->
