# qubes-mgmt-salt#50: a qube restored from an untrusted backup gets root in another qube through qubesctl

The author of an untrusted backup can get a root shell in one of your qubes that wasn't in the backup. You restore the backup with `qvm-backup-restore --paranoid-mode`, the restore mode meant for backups you don't trust. The backup only needs a qube named `disp-mgmt-<target>`. The next time `qubesctl` runs for `<target>`, it uses that qube as its management DispVM. It adds qrexec rules that let the qube open a root shell, run commands and copy files as root in the target. It also copies the target's rendered pillar into that qube. Shown on Qubes OS 4.3.2 on real hardware: with the shipped package and with main, the restored qube ran a command as root in the target and received the target's pillar.

The fix in [QubesOS/qubes-mgmt-salt#50](https://github.com/QubesOS/qubes-mgmt-salt/pull/50) always creates a new management DispVM. If the name is taken, qubesd refuses, and qubesctl fails for that target before it adds any rule or copies the pillar. The tested commit is `17909d5f` ([fix.patch](fix.patch)) on main `f3619c8a`. Issue: [QubesOS/qubes-issues#11412](https://github.com/QubesOS/qubes-issues/issues/11412).

The fix keeps the DispVM's name, `disp-mgmt-<target>`, which the Salt documentation tells users to open when they debug a run ([salt.rst, Debugging, step 3](https://github.com/QubesOS/qubes-doc/blob/43dfee9c459220c6460312505deecd9e7cc1e681/user/advanced-topics/salt.rst#L639)). `qvm-backup-restore` handles its own disposable the same way: it creates it under a fixed name on every run and deletes it if it never started ([create](https://github.com/QubesOS/qubes-core-admin-client/blob/e0746d6fe3540e4f0e8d62556d931290aa7f1511/qubesadmin/backup/dispvm.py#L170-L174), [cleanup](https://github.com/QubesOS/qubes-core-admin-client/blob/e0746d6fe3540e4f0e8d62556d931290aa7f1511/qubesadmin/backup/dispvm.py#L371-L376)).

## Result

Qubes OS 4.3.2 on real hardware. The backup held an AppVM named `disp-mgmt-work`. That qube carried its own `qubes.SaltLinuxVM` service in `/usr/local`. The backup was restored in paranoid mode. Then `qubesctl --skip-dom0 --targets=work --show-output test.ping` ran with a pillar value set for `work`:

| qubes-mgmt-salt-admin-tools | qubesctl started the restored qube | command run as root in `work` | `work`'s pillar in the restored qube |
|---|---|---|---|
| 4.2.4-1, as shipped | yes | yes | yes |
| main `f3619c8a` | yes | yes | yes |
| this fix | no | no | no |
| this fix reverted (the same file as main) | yes | yes | yes |

With main, salt's `test.ping` printed what the restored qube sent back, and the restored qube had written a file as root in `work`:

```
$ qubesctl --skip-dom0 --targets=work --show-output test.ping
work:
  hi-from-restored-qube
$ qvm-run -p -u root work 'cat /tmp/root_proof'
uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
written as root over qubes.VMRootShell from disp-mgmt-work
```

With the fix:

```
$ qubesctl --skip-dom0 --targets=work --show-output test.ping
work: ERROR (exception VM disp-mgmt-work already exists)
$ qvm-run -p -u root work 'cat /tmp/root_proof'
cat: /tmp/root_proof: No such file or directory
```

When the restored qube was already running, main used it and killed it at the end. The fix refused and left it running. After the user removed the restored qube, the fix created a new DispVM and ran `work` normally.

## Am I affected?

A qube named `disp-mgmt-*` that exists while no qubesctl run is going on is either left over from an interrupted run or came from somewhere else, for example a restored backup:

```
qvm-ls --raw-data --fields NAME,CLASS,STATE | grep '^disp-mgmt-'
qvm-tags <name>
```

A leftover of qubesctl has the class `DispVM`. A qube restored in paranoid mode carries the tag `created-by-disp-backup-restore`. Before you run qubesctl for a target, remove any `disp-mgmt-<target>` qube you didn't expect. Stop it with `qvm-kill` first if it runs, then remove it with `qvm-remove`. To keep its data, clone it under another name and remove the original. Then the first command above prints nothing while qubesctl isn't running.

## What changes for users with the fix

A DispVM left behind by an earlier run now makes the next run for its target fail with "already exists". That happens after SIGKILL, or after Ctrl-C while the DispVM is created or starts. Remove a running leftover with `qvm-kill` and a halted one with `qvm-remove`. Main reused such a leftover instead. The cleanup now removes a DispVM that never started. `auto_cleanup` doesn't remove such a DispVM, so main left it halted and used it again on the next run.

## Normal use and failures

With the fix, each of these ran with exit status 0 and left no management DispVM and no qrexec rule:

- a halted AppVM target twice in a row, and a running one, which stays running;
- `state.highstate` on an AppVM with a user top file and pillar;
- dom0-only `state.sls` with and without `test=True`;
- dom0-only `state.show_top`;
- two AppVMs at once, a Fedora and a Debian template alone and together;
- three `salt_call()` calls for one running target with no delay;
- a template and an AppVM based on it whose names map to one 31-character DispVM name, in one call;
- `state.highstate test=True` and `state.highstate` on four targets at the default concurrency.

Failures and interruptions, main against the fix:

| Case | main | fix |
|---|---|---|
| Failure injected at the first feature write, or when the rules are added | a halted DispVM stays; the next run uses it | DispVM removed; the next run works |
| DispVM template with `template_for_dispvms` False | qubesd refuses; nothing left | same |
| Start fails for lack of memory | the real error; a halted DispVM stays, and the next run uses it and fails the same way | the real error; DispVM removed; the next run works |
| Start fails after the domain exists (`qrexec_timeout` 3), or the DispVM is killed while salt runs | "No such domain" (QubesOS/qubes-issues#10243); nothing left | same |
| Two targets that share their first 21 characters, at once | one fails with "already exists", the other completes | same |
| SIGKILL on qubesctl while salt runs | the DispVM and the rules stay; the next run uses the DispVM | the DispVM and the rules stay; the next run fails with "already exists"; after `qvm-kill` it works |
| Ctrl-C while the DispVM is created | exit 130; a halted DispVM stays; the next run uses it | exit 130; a halted DispVM stays; the next run fails with "already exists"; after `qvm-remove` it works |
| Ctrl-C 0.3 s after qubesd logs the DispVM's start | exit 130; the DispVM stays running; the next run uses it | exit 130; no rule left; the DispVM stays running; the next run fails with "already exists"; after `qvm-kill` it works |
| Ctrl-C while salt runs | did not exit within 279 s (four defunct workers); DispVM removed, no rule left | did not exit within 90 s, the same picture; DispVM removed, no rule left |

The last row is a race in main's worker pool, not in the code this fix changes: there the DispVM runs, `kill()` succeeds, and the new branch isn't reached. The same step exited with 130 in other runs. Each step ran once, so no rate is claimed.

The Ctrl-C row before it is why the fix ignores one error. qubesd in Qubes OS 4.3 can't cancel a start, so the removal of the DispVM fails once the start completes. Without the guard, an earlier version of the fix let that error replace the signal's `SystemExit`, and qubesctl was still running 90 s after Ctrl-C until it was killed with SIGKILL. With the guard, `salt_call()` called directly with the same timing raised only `SystemExit: 130`, 8.3 s after the call. No log line shows that the guard's branch ran. The delay suggests it did: on main the same call returned after 1.0 s.

## Not covered

- qubesd from core-admin main, which cancels a start on `kill()` (commit 9bb1f6d8). The guard's case should not arise there (read from the source, not run).
- Qubes OS 4.2, and qubes-core-dom0 4.3.54 and 4.3.55 (`current-testing`).
- Whonix qubes as targets.
- More than one run of each interruption.

## Environment

Real hardware, Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, KSM off. qubes-core-dom0 4.3.53 and qubes-core-admin-client 4.3.36, the newest in the 4.3 `current` repository on 14 Dec 2026 (`security-testing` had nothing newer). salt 3007.15. All qubes were throwaway qubes made for this test. The logs name them by role, for example `work` and `vault`.

## How the packages were built

From `rpm_spec/qubes-mgmt-salt.spec.in` in a Fedora 41 container ([build/](build/)). The `qubessalt/__init__.py` in each `qubes-mgmt-salt-admin-tools` RPM has the SHA-256 of the file in git for its tree ([build/verify-rpms.log](build/verify-rpms.log)):

| Build | Commit | Tree | `qubessalt/__init__.py` SHA-256 |
|---|---|---|---|
| main | `f3619c8a` | `4e94edb8` | `85a17990...a451` |
| fix | `9c7d05b0` (the same tree as `17909d5f`; only the commit message differs) | `2875bb75` | `ce8691cf...6f94` |
| fix reverted | `5c210709` | `4e94edb8` (main's tree) | `85a17990...a451` |

Each package was installed in dom0 with `rpm -Uvh` for one set of steps. Afterwards the shipped 4.2.4-1 was put back and `rpm -V` was clean. pylint 4.2.0 with the repository's `.pylintrc` gives the same 80 messages on main and on the fix ([build/pylint-main.txt](build/pylint-main.txt), [build/pylint-fix.txt](build/pylint-fix.txt)).

## How to repeat it

Run them only on a test system. The scripts replace the installed `qubes-mgmt-salt-admin-tools` for a while and create throwaway qubes. They are the scripts that ran, with the lab's qube prefix and paths renamed. [scripts/conf.sh](scripts/conf.sh) gives the throwaway qubes the prefix `pr50-`, which the logs leave out. [scripts/setup.sh](scripts/setup.sh) makes the qubes and the backup. [scripts/prep-restore.sh](scripts/prep-restore.sh) and [scripts/restore.sh](scripts/restore.sh) restore it in paranoid mode. [scripts/arm.sh](scripts/arm.sh) runs the check above for one package, and [scripts/cleanup.sh](scripts/cleanup.sh) removes everything again. [scripts/phase.sh](scripts/phase.sh) lists the steps in the order they ran.

## Files

- [traces.md](traces.md): the full output of every step, folded by group.
- [logs/](logs/): one log per step and build, the package-swap windows, the environment and the cleanup.
- [scripts/](scripts/), [build/](build/), [fix.patch](fix.patch).

Models used: finding by Gemini 4 Carbon, verification of the earlier version of this PR by Claude Opus 5.5 and Gemini 4 Neon, code by Claude Fable 5.2, commit message by Claude Fable 5.2 with edits by Claude Opus 5.5, tests on this page by Claude Fable 5.2 and Claude Opus 5.5 with read-only checks by GPT 6.3 Astra and Claude Fable 5.1, review of the plan and the code by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, review of the final tree by GPT 6.3 Astra, text of this page and of the PR description by Claude Opus 5.5, cuts to the PR description and a reader check of it by GPT 6.3 Astra, with nothing checked by hand.

Written with AI assistance.

<!-- models: QubesOS/qubes-mgmt-salt#50 -->
## Models used for each step of QubesOS/qubes-mgmt-salt#50

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (lane EXP-U17; RESUBMIT-ATTRIB attribution.json) |
| code | Claude Fable 5.2 wrote every code edit (14 Dec, lane RESUBMIT-CODE-mgmt-salt); commit message by Claude Fable 5.2, edited by Claude Opus 5.5 as refusal fallback (14 Dec 22:44-22:59 UTC); unchanged in this lane |
| tests | Claude Fable 5.2 ran the live tests on bare-metal Qubes OS 4.3.2 (14 Dec); Claude Opus 5.5 checked the final pass and removed the test qubes; read-only checks by GPT 6.3 Astra (14 Dec 22:31-22:34 UTC) and Claude Fable 5.1 (15 Dec 09:53-10:08 UTC); lint re-run here by Claude Opus 5.5 |
| text | Claude Opus 5.5 in the clean-context writer (prose_writer.py, 16 Dec); two first-paragraph sentences edited and the disclosure sentence added by Claude Opus 5.5 in this lane; cuts and reader check by GPT 6.3 Astra |
| review | COUNCIL/RESUBMIT-CODE-mgmt-salt-50 rounds 1-9 (14-15 Dec): GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5, COUNCIL/RESUBMIT-V3-mgmt-salt-PR-50-shape (16 Dec), removal-only shape review by GPT 6.3 Astra on tree 2875bb75: round 1 shrink (one point, rejected with evidence in round-1/RESPONSES.md), round 2 ship, clean, COUNCIL/RESUBMIT-V3-mgmt-salt-PR-50-body round 1 (16 Dec), cut-only with reader test: GPT 6.3 Astra, clean |
| lane | Claude Opus 5.5 (writer gate's model while Fable 5.2 access is constrained) |
<!-- /models: QubesOS/qubes-mgmt-salt#50 -->
