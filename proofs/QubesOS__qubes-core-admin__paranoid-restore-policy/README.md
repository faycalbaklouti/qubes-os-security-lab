# Paranoid mode restore aborts when a qube's template is missing (QubesOS/qubes-issues#8481)

A paranoid mode restore exits with an error and restores nothing when a qube in the backup has a template that
is neither in the backup nor on the system. The two options for that case, `--ignore-missing` and
`--skip-broken`, don't help. The restore fails with "Failed to access 'default_template' property" before it
looks at them. This happens, for example, when a backup of app qubes only is restored on a new installation
whose templates have other names.

This page is the test record for the revision of QubesOS/qubes-core-admin#1026, which lets the restore read the
two properties it asks for.

| | |
|---|---|
| Commits | `e0c455bb` "Allow reading default templates in paranoid mode restore" ([patch](patches/0001-Allow-reading-default-templates-in-paranoid-mode-res.patch)) and `40d5aff1` "tests: paranoid mode restore with a missing template" ([patch](patches/0002-tests-paranoid-mode-restore-with-a-missing-template.patch)), on `main` `a9419362` |
| Changed | three lines in `qubes-rpc-policy/85-admin-backup-restore.policy`, one integration test in `qubes/tests/integ/backupdispvm.py` (+26) |
| Tested on | Qubes OS 4.3.2 with `qubes-core-dom0` 4.3.53, stock and rebuilt with the policy change |

## Cause

In paranoid mode the restore runs in a disposable, `disp-backup-restore`. A policy file lists the Admin API
calls that disposable may make. For a qube whose template is missing, the restore looks for a replacement. It
reads a global property: `default_template`, or `default_dispvm` when the qube is a disposable. It reads it
before it looks at the two options. The policy file doesn't list that read, so the read is refused, and the
refusal ends the whole restore.

The policy commit adds the two reads:

```text
## Allow checking the default templates, to replace missing ones
admin.property.Get     +default_template       @tag:backup-restore-mgmt dom0                 allow target=dom0
admin.property.Get     +default_dispvm         @tag:backup-restore-mgmt dom0                 allow target=dom0
```

The restore disposable can already list every qube. The two reads tell it which of them, if any, are the
defaults.

## Live test

The backups were made with the stock package, into the qube `backup-store`. The qubes in them were then removed.

| Backup | Holds | Template missing at restore |
|---|---|---|
| `bk-m1` | the app qubes `mail` and `keep` | the template of `mail` |
| `bk-m2` | the named disposable `scan` and the app qube `keep` | the disposable template of `scan` |
| `bk-k` | `keep` | none |

`mail` and `keep` each had a marker file. Every restore is
`qvm-backup-restore --paranoid-mode --auto-close -d backup-store` with the option in the table. Each ran with the
signed stock package, then with the rebuilt one, then with the stock one again where the table says so.

### An app qube with a missing template

| Restore | Stock 4.3.53 | Rebuilt with the two rules | Stock again |
|---|---|---|---|
| `bk-m1` with `--ignore-missing` | exit 1, "Failed to access 'default_template' property"; nothing restored | exit 0; `mail` and `keep` restored, `mail` on the default template, marker file intact | exit 1, same error |
| `bk-m1` with `--skip-broken` | exit 1, same error; nothing restored | exit 0; `keep` restored, `mail` skipped as the option says | not run |

Logs: [02-stock.log](live/02-stock.log), [03-rebuilt.log](live/03-rebuilt.log) (package swap, all steps, swap
back), [04-stock-again.log](live/04-stock-again.log). The same output arranged for a PR description:
[traces.md](traces.md).

### A named disposable with a missing disposable template

For these runs `default_dispvm` was set to `default-dvm`, as on a standard installation, and reset afterwards.

| Restore | Stock 4.3.53 | Rebuilt with the two rules | Stock again |
|---|---|---|---|
| `bk-m2` with `--ignore-missing` | exit 1, "Failed to access 'default_dispvm' property"; nothing restored | exit 0; `keep` restored, marker file intact; `scan` not restored | exit 1, same error |
| `bk-m2` with `--skip-broken` | exit 1, same error; nothing restored | exit 0; `keep` restored, marker file intact; `scan` skipped as the option says | not run |

With the stock package the missing template of one disposable costs the whole restore, `keep` included. With the
two rules the rest of the backup is restored.

The named disposable itself is still not restored in paranoid mode. With `--ignore-missing` the restore now
learns the default, `default-dvm`, and asks dom0 to create the disposable. That call,
`admin.vm.Create.DispVM`, is not in the policy file either. The restore logs "Error restoring VM scan, skipping:
Service call error: Request refused" and goes on. This change doesn't add that call.

Logs: [02-stock.log](live-dispvm/02-stock.log), [03-rebuilt.log](live-dispvm/03-rebuilt.log),
[04-stock-again.log](live-dispvm/04-stock-again.log).

The first system has no `default_dispvm`. The same two restores ran there too, as cases 3 and 4 of the logs in
`live/`. With the rebuilt package both exit 0 and restore `keep`. With the stock package `--skip-broken` exits 1
with the same error. The stock run with `--ignore-missing` gave no result there: the restore disposable ended
before it printed anything.

### Calls from a qube tagged like the restore disposable

The qube `probe` carried the tag of the restore disposable and made each call with `qrexec-client-vm`.

| Call | Stock | Rebuilt | Stock again |
|---|---|---|---|
| `admin.property.Get+default_template` on dom0 | refused | `fedora-44-xfce` | refused |
| `admin.property.Get+default_dispvm` on dom0 | refused | answered, empty value (none is set there) | refused |
| `admin.property.Get+default_netvm` on dom0 | refused | refused | refused |
| `admin.property.Get+clockvm` on dom0 | refused | refused | refused |
| `admin.vm.property.Get+provides_network` on another qube | `False` | `False` | `False` |
| `admin.vm.property.Get+netvm` on another qube | refused | refused | refused |
| `admin.vm.notes.Get` on another qube | refused | refused | refused |

### Integration test

`test_020_restore_missing_template` backs up one qube without its template, removes the test qubes, and restores
the qube in paranoid mode with `--ignore-missing`. It ran the way openQA runs it, with qubesd stopped and as
root, from the file of commit `40d5aff1`.

| Package | Result |
|---|---|
| Stock 4.3.53 | fails: "qvm-backup-restore: error: Failed to access 'default_template' property" ([log](integ/01-stock.log)) |
| Rebuilt with the two rules | passes ([log](integ/03-rebuilt.log)) |
| Stock again | fails with the same error ([log](integ/05-stock-again.log)) |

### Must keep working

These checks were in the script before the first run.

| Behaviour the changed file also serves | Check | Result |
|---|---|---|
| A paranoid mode restore when every template exists | `bk-k` | exit 0 and `keep` restored, with the stock and with the rebuilt package |
| A normal restore in dom0 | `bk-m1` with `--ignore-missing`, without `--paranoid-mode` | exit 0, both qubes restored, `mail` on the default template, with both packages |
| Everything else stays refused for the restore disposable | the other five calls of the table above | the same answer with every package |
| The policy file loads | `qubes-policy-lint` on the rebuilt package's file | exit 0, and exit 1 on a file with a deliberate mistake ([log](live-dispvm/05-policy-journal-and-lint.log)) |

### Environment

| | |
|---|---|
| Systems | Qubes OS 4.3.2 (R4.3) running as QEMU/KVM guests, Xen 4.19.6. One system is shared with other test runs: the `bk-m1`, `bk-k` and `probe` runs ([00-env.log](live/00-env.log)). One is private: the integration test and the `bk-m2` runs with a default disposable template ([00-start.log](integ/00-start.log)) |
| KSM | off in dom0, on at the KVM hosts. Nothing in this test depends on timing or memory |
| `qubes-core-dom0`, stock | 4.3.53-1.fc41, the signed package (`rpm -K`: digests signatures OK). It is the newest in `current`; `security-testing` has none; 4.3.55 in `current-testing` has the same policy file, without the two rules ([00-repositories.txt](live/00-repositories.txt)) |
| `qubes-core-dom0`, rebuilt | 4.3.53-1.pr1026.fc41: tag `v4.3.53` with the three policy lines, built with the repository's own spec in a Fedora 41 container ([build-rpm.sh](scripts/build-rpm.sh), [hashes](rpm-build/SHA256SUMS)) |
| `qubes-core-admin-client` | 4.3.36 in dom0 and in the `fedora-44-xfce` template, which the restore disposable is based on, on both systems ([07-client-version.log](integ/07-client-version.log)) |

The two packages differ only in the policy file and the build date in one man page
([payload-diff.txt](rpm-build/payload-diff.txt)). The three lines are those of the policy commit
([policy-on-v4.3.53.diff](patches/policy-on-v4.3.53.diff)). On `release4.3` the policy commit cherry-picks
without a conflict. The test commit doesn't: the test helper there doesn't pass options on to the restore
([cherry-pick-release4.3.log](unit/cherry-pick-release4.3.log)).

Each package swap held the package lock of its system. `rpm -V qubes-core-dom0` printed the same single line
before and after (`/var/run/qubes`, a mode difference that was there before the test). I removed all test qubes
at the end ([05-cleanup.log](live/05-cleanup.log), [06-cleanup.log](integ/06-cleanup.log)).

## Unit checks and CI commands

Fedora 41 container with the packages of the repository's test and lint jobs
([Containerfile](scripts/Containerfile)).

| Run | Result |
|---|---|
| The policy file before and after, evaluated with the qrexec policy parser for 14 calls | the two reads change from denied to allowed; the other 12 answers stay ([policy-eval.txt](unit/policy-eval.txt)) |
| `black -l80 --check`, `pylint`, `mypy` on `qubes`: on `main`, on the policy commit alone, on both commits | exit 0, pylint 10.00/10, on all three |
| `qubes/tests/api_admin.py`, `ext_admin.py`, `ext_gui.py`, `backup.py` | 328 passed, 5 skipped, on all three |

Logs: [checks-main-a9419362.log](unit/checks-main-a9419362.log),
[checks-policy-commit-e0c455bb.log](unit/checks-policy-commit-e0c455bb.log),
[checks-both-commits-40d5aff1.log](unit/checks-both-commits-40d5aff1.log).

## Not covered

- Real hardware. Qubes OS ran as a QEMU/KVM guest, and the test is functional only.
- Restoring a named disposable in paranoid mode. It still fails, as described above.
- The existing test `test_000_basic_backup` as a regression check. I started it once with the rebuilt package and
  it didn't finish within 45 minutes on the test system, so it gives no result
  ([log](integ-earlier/02-rebuilt-with-test_000-timeout.log)).
- Qubes OS 4.2 and older.

## About the logs

The raw logs name each test qube with a prefix for this test run. The published copies have neutral names
instead of the names of the test setup. The prefix is removed from qube names, so `keep` is a role name. The
qube `mail` is called `work` in the scripts. It has another name here because the shared system has a qube named
`work` of its own. The directory of the test scripts and the local container image are renamed. A filter replaces
list lines that name qubes of other test runs by one counted line, and it cuts bookkeeping lines of the test
system with a marker ([publish_filter.py](scripts/publish_filter.py)). Command output is otherwise unchanged.

The listings of the first system also show `office-dvm` and `plain`. They belong to another test of mine that
ran on the same system.

Neither test system has a logged-in desktop session. The scripts start the GUI daemon for the restore disposable
themselves, so that the terminal window of the restore can open ([common.sh](scripts/common.sh)). For the same
reason no policy agent runs, and the policy daemon logs "error calling qrexec-policy-agent in dom0" after every
refused call, with every package. It logs no error about the policy file.

The folder `integ-earlier/` has the runs of the first form of the test, which kept the backup in a directory.
They gave the same results: fail, pass, fail. One attempt there ended in a setup error before the restore
started, because the backup qube took too long to start.

This record replaces the one for the first version of the PR. That version added four more rules: creating
disposables, writing qube notes and reading tags. They are no longer part of the PR. The two rules that remain
are character for character those of the first version. No record says which model wrote that version on 12 Dec.

<!-- models: QubesOS/qubes-core-admin#1026 -->
## Models used for each step of QubesOS/qubes-core-admin#1026

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | a user (UndeadDevel, QubesOS/qubes-issues#8481) |
| code | Claude Fable 5.2 (lane RESUBMIT-CODE-core-admin-w2d, 14 Dec: policy comment, test, both commit messages; the two rule lines equal those of the first version, whose patch RESUBMIT-ATTRIB gives to Claude Opus 5.5); commit layout kept unchanged in this lane |
| verification | Claude Fable 5.2 (lane w2d: policy evaluation, CI commands, live runs, integration test runs); Claude Opus 5.5 (lane w2d, 15 Dec: round-3 responses); first version: Claude Opus 5.5 (L1-e2e-dom0) |
| review | 14-15 Dec council (lane w2d): GPT 6.3 Astra, Claude Opus 5.5, Gemini 4 Neon, Gemini 4 Carbon (rounds 1-4, shape round 4), 16 Dec council (this lane): GPT 6.3 Astra (plan round 1, shape round 2, cut-only body round 1) |
| text | Claude Opus 5.5 (prose_writer.py in a clean context, model claude-opus-5-5); trailer and disclosure by Claude Opus 5.5 (this lane); cut-only round GPT 6.3 Astra |
| kind judgement | Claude Opus 5.5 (this lane): bug, priority high to match P: major on the issue, after GPT 6.3 Astra's plan-round point |
| decision facts item | Claude Opus 5.5 (this lane, 16 Dec) |
<!-- /models: QubesOS/qubes-core-admin#1026 -->

Models used: patch by Claude Fable 5.2, verification by Claude Fable 5.2, review by GPT 6.3 Astra, Claude Opus 5.5, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Fable 5.2.

Written with AI assistance.
