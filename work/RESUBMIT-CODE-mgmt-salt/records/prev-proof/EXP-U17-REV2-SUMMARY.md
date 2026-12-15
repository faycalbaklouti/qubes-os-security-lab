# EXP-U17-REV2: revised qubes-mgmt-salt fix (reused `disp-mgmt-<target>` qube) with a three-arm proof

Status: done. The revised fix is committed (unsigned), proven three-arm in a private nested Qubes OS 4.3.2 lab, the
proof is published, and the item is queued as `JUDGE-QUEUE/items/EXP-U17-rev2-01-qubes-mgmt-salt.json` (new-pr,
`[sec:mid]`). Nothing was posted on GitHub, mailing lists or Matrix, and no subagents were started.

## The revision

Starting point: EXP-U17-rev's commit `b3e0430f` on QubesOS/qubes-mgmt-salt main `f3619c8a`, held by the judge
(`JUDGE-QUEUE/held/EXP-U17-rev-01-qubes-mgmt-salt.md`) after Fable's review (`EXP-U17-fablecr/SUMMARY.md`).

| Asked for | Done | Evidence |
|---|---|---|
| Drop the retry loop | `salt_call()` builds `disp-mgmt-<first 12 chars of target>-<8 hex>` once and calls `add_new_vm()` once, where main does; a clash fails with qubesd's own error. Diff vs main 16+/12- (b3e0430f: 31+/13-) | `logs/diffstat-vs-main.txt`, `logs/diff-vs-b3e0430f.txt` |
| Rewrite the commit message | says what the shared-prefix case does (second worker uses the first worker's DispVM, or fails on the taken name) and why the cleanup ignores `QubesVMNotFoundError` (qubesd on main removes a DispVM whose start failed, core-admin 4a97c1bf) | `logs/commit-message.txt` |
| Claim no unit tests the change doesn't add | none in the commit message or the planned PR body | `logs/commit-message.txt`, `planned/pr-body.md` |
| (hold's unblock list, one token) name the exception in the cleanup | `except KeyError` -> `except qubesadmin.exc.QubesVMNotFoundError` around the delete; same behaviour, the client class subclasses KeyError | `logs/diff-vs-b3e0430f.txt` |

Commit `9fc7795c6426572ce3b094367c76564f4d2e56a6`, tree `4a8501ba774412dc372c539a1bbd3709ca349863`, parent
`f3619c8a669cc76961f551fae64ed618b0d6e4bb` (upstream main at ~15:50Z), author and committer faycalbaklouti,
unsigned; branch `fix/unique-disp-mgmt-qube` in `work/qubes-mgmt-salt`, `fix.patch`, `fix.bundle` (verifies). The
lab runs used commit `27bb7960` with the same tree; after the runs only the message was amended to name core-admin
4a97c1bf (`logs/build-info.txt`, last lines). pylint 4.2.0 with the repo's `.pylintrc`: same messages as main plus
one `consider-using-f-string` on the new `.format()` line, like the line above it (`logs/pylint-compare.txt`).

## Proof

Private nested Qubes OS 4.3.2 lab `u17r2` booted from the shared base image (KSM on at L0), dom0 boot_id
`74b58fe0-3bf1-45a2-bc6f-80bb65ccc583`; dom0 packages match a lab updated from current + security-testing the same
day (qubes-mgmt-salt 4.2.4-1, core-dom0 4.3.53-1, core-admin-client 4.3.36-1, qrexec-dom0 4.3.15-1, salt 3007.15-2)
(`raw/logs/setup.log`, `raw/logs/arm-*.log`). RPMs built from main, fix and fix reverted the way builderv2 prepares
the sources; packaged `qubessalt/__init__.py` equals git for each, main and revert are byte-identical
(`build-rpms.sh`, `logs/build-info.txt`, `logs/build-*.log`). A real `qvm-backup` + `qvm-backup-restore
--paranoid-mode` put an AppVM named `disp-mgmt-e2e-u17r2-victim` on the system (`raw/logs/setup.log`,
`raw/logs/restore.log`).

| Package | qubesctl used the restored qube | root file in the target | pillar into the restored qube | Test | Log |
|---|---|---|---|---|---|
| 4.2.4-1 as shipped | yes | yes | not checked | fails | `raw/logs/arm-stock.log` |
| main `f3619c8a` | yes | yes | yes | fails | `raw/logs/arm-main-rerun.log` |
| fix `27bb7960` | no (new `disp-mgmt-e2e-u17r2-vi-0a57453e`) | no | no | passes | `raw/logs/arm-fix.log` |
| fix reverted `a6168a49` | yes | yes | yes | fails | `raw/logs/arm-revert.log` |

The first main run (`raw/logs/arm-main.log`) also started the restored qube but stopped at "Failed to copy Salt
configuration", because the stock run had left files in that persistent qube; from then on `arm.sh` resets the
restored qube to its post-restore state first, and main was rerun that way.

Must keep working, with the fix (`raw/logs/mustkeep-fix.log`, `templates-fix.log`, `parallel-fix.log`,
`prestart-fix.log`, `startfail-fix.log`, `policy-after.log`): AppVM target `True`; `state.highstate` with a user top
file and pillar applied (`pillar token: pillar-ok-7741`); dom0-only `state.sls` with no `disp-mgmt` activity; Fedora
and Debian templates `True` one at a time (both at once ran out of nested-lab CPU and was stopped after 11 minutes,
`raw/logs/lab-settings.log`); two targets sharing 21 characters both `True` with separate DispVMs, while main and
the revert fail the second with `VM disp-mgmt-e2e-u17r2-sharedprefi already exists` (`parallel-main.log`,
`parallel-revert.log`); unusable management template gives a clear error and leaves nothing; an injected failure
before start leaves nothing (main leaves `disp-mgmt-e2e-u17r2-plain`, `prestart-main.log`); no qubesctl policy file
or management DispVM left at the end.

QubesOS/qubes-issues#10243 (claimed, `logs/issue-claim.txt`): on 4.3.2's qubesd a failed management-DispVM start
shows the real error with both builds, but main leaves the failed qube behind and the fix removes it
(`startfail-main.log`, `startfail-revert.log`, `startfail-fix.log`). With qubesd changed by one line to remove the
failed disposable as main's qubesd does (upstream 148927e0, restored afterwards with `rpm -V` clean), main prints
`No such domain: 'disp-mgmt-e2e-u17r2-plain'` and the fix prints `Not enough memory to start domain ...`
(`newqubesd.log`, `startfail-*-newqubesd.log`). The second error in #10243 (`Request refused`, retcode 126) is
unchanged (`reqrefused-fix.log`), so the PR says "Related to".

Lab-only settings, recorded in `raw/logs/lab-settings.log`: lightdm autologin (the paranoid restore waits for a GUI
session in its disposable; the first attempt hung at the login screen and was stopped), sys-net, sys-firewall,
sys-usb and sys-whonix shut down or killed for memory and CPU. Not covered: qubesd from core-admin main, salt states
that need network, two templates at once.

Published: tracker `cb6b764` (folder replaced, old unit-test file removed) and `26aa2ce` (index row updated)
(`logs/publish.txt`):
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cb6b764d49b4a3563a71780db4242607d4289d9c/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md

Lab destroyed: QEMU stopped, `/srv/e2e/u17r2` removed, no processes left; pylint venv on aws removed
(`logs/cleanup.txt`).

## Judge queue

`/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/EXP-U17-rev2-01-qubes-mgmt-salt.json`: kind new-pr,
target QubesOS/qubes-mgmt-salt, planned `planned/pr-title.txt` ("Always create a new management DispVM [sec:mid]"),
`planned/pr-body.md` (51,199 characters, six folded traces, "Related to QubesOS/qubes-issues#10243", "Written with
AI assistance." last), `fix.bundle`, `fix.patch`, proof README; not_before empty (security fix, 13 Dec rule). The
notes carry the provenance: claim confirmed by Gemini 4 Neon (EXP-U17-ver, EXP-U17-sec2), judged [sec:mid] by Opus
5.5 (JQ-EXP-U17-rev) after Fable's code review (EXP-U17-fablecr).

## Models

All work in this lane ran on anthropic/claude-opus-5-5 (reasoning max), with no refusal and no fallback.

## Open

- For the judge: an independent review of the revised diff (nobody but its author has reviewed it; the hold allows
  the next Opus 5.5 judge to do it), the clarity judgement of the planned body, signing with C639016166787AC6
  (check tree `4a8501ba`), and posting. The older held items EXP-U17-rev-01 and EXP-U17-ver-01 are superseded.
- For the orchestrator: whether to add "Affects 4.3" on #10243 (the exact error appears on 4.3 only once release4.3's
  3b2dcc1b ships); a backport offer after main merges (the commit doesn't cherry-pick onto release4.3, and per-run
  log files stay on 4.3's qubesd); qubes-ansible's proxy strategy uses the same lookup-then-reuse pattern (not
  analysed).
