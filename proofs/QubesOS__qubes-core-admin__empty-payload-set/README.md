# QubesOS/qubes-core-admin#1019: qubesd on main accepts an empty firewall rule list and empty notes again (live test)

On the main branch, qubesd rejected an empty firewall rule list and empty notes with "expected payload". That breaks deleting the last firewall rule of a qube, clearing its notes, and cloning or restoring a qube whose rule list is empty. The clone and the restored qube kept the default `action=accept` rule instead. With the fix, all of these worked again. The test ran on 12 Dec 2026 on Qubes OS 4.3.2 under KVM, with dom0 packages built from `main`. The runs are [arm-main.txt](arm-main.txt) and [arm-fix.txt](arm-fix.txt).

The fix is QubesOS/qubes-core-admin#1019, still open on 18 Dec 2026, for QubesOS/qubes-issues#11400. Its description links this page and [the checks of its two commits](../QubesOS__qubes-core-admin__1019-commits/README.md). The PR was split into the fix and its tests on 16 Dec.

## The cause

An empty payload is a valid request for `admin.vm.firewall.Set` and `admin.vm.notes.Set`: an empty rule list, and empty notes. On the Qubes OS 4.4 development branch at `d6f47cb4`, qubesd returns `ProtocolError: expected payload`. Both methods are declared with `wants_payload=True` since `0843cf91`, from QubesOS/qubes-core-admin#751. The fix sets `wants_payload=None`, two lines, and adds two unit tests.

## Result

`Q` is the test qube.

| Scenario | 4.3.53 | `main` `d6f47cb4` | `main` + fix |
|---|---|---|---|
| `qvm-firewall Q reset; qvm-firewall Q del --rule-no 0` | empty list | `ProtocolError: expected payload`, list stays `action=accept` | empty list |
| `qubesd-query -e dom0 admin.vm.firewall.Set Q` | `0` | `2 ProtocolError expected payload` | `0` |
| `qvm-notes --force --delete Q` | cleared | `expected payload`, notes kept | cleared |
| `qvm-clone` of a qube with an empty list | (not run) | exit 1, clone left with `action=accept` | clone has an empty list |
| restore of a 4.3 backup of that qube | (backup made here) | "Failed to set firewall/notes", exit 0, restored qube has `action=accept` | restored qube has an empty list |
| delete a rule that isn't the last; send a bad rule | works; rejected | works; rejected | works; rejected |

## Unit tests

- Two tests cover the change: `test_580a_firewall_set_empty` and the empty-note case in `test_notes_set`. They pass on release4.3 at `271eeb6a`, fail on main with `expected payload`, and pass with the fix.
- In the full runs of `api_admin.py` and `api.py`, only those two tests differ between main and the fix. On both, 34 device tests fail, because the test host lacks the `testclass` device entry point.
- On the `main` branch of the client, the new `test_022_del_last_rule` passes. It expects the payload `b''`.

## What was tested

Qubes OS 4.3.2 ran as a KVM guest with Xen 4.19.6 and the dom0 kernel 6.18.64-1.qubes.fc41. KSM was off in dom0, and nothing in this test depends on timing or memory. Only `qubes-core-dom0` was swapped, in this order:

| Build | Version |
|---|---|
| stock | 4.3.53 |
| `main` `d6f47cb4` | `4.4.1-1.l1d6f47cb4`, built as an RPM |
| `main` + fix | `4.4.1-1.fw44fix` ([SOURCE_COMMIT](SOURCE_COMMIT)) |

The package with the fix has the sha256 `5ebdc5b1f2a8680ecb732b1b3dd64544be92741a9bc2068f54afe612b4b1cbf6`.

The client stayed at `python3-qubesadmin` and `qubes-core-admin-client` 4.3.36. Its code for these calls is the same on the client `main` at `9bd168a0`. After the runs dom0 went back to 4.3.53, and `rpm -V` was clean. The throwaway test qubes, whose names begin with `e2e-fw44-`, were removed.

## Not covered

- Real hardware: the system was a KVM guest.
- The Notes tab of Qube Manager, which calls `set_notes("")`. It was read from the source, not run.
- The Salt state `qvm.firewall`.
- The `qvm-wireguard` tool of qusal, read from the source, not run. It runs a reset and then `del --rule-no 0` under `set -eu`.
- Network traffic. The test qube had no net qube, so only the rule list showed the accept rule after cloning and restoring.

## Files

- [arm-stock.txt](arm-stock.txt), [arm-main.txt](arm-main.txt) and [arm-fix.txt](arm-fix.txt): steps 1 to 6 with each build. Their step 7 used a wrong restore command line, which ended in a usage error. Its "restored as: <none>" line comes from a bug in the name matching of the test script, not from Qubes.
- [restore-main-fix.txt](restore-main-fix.txt): the restore run again with the right command, with `main` and with the fix.
- [restore-check.txt](restore-check.txt): the rules of the source qube and of the two restored qubes, read afterwards on 4.3.53.
- [live-run.log](live-run.log) and [live-restore.log](live-restore.log): the raw run logs.
- [live-run0-first-attempt.log](live-run0-first-attempt.log) and [live-restore-attempt1-bad-flag.log](live-restore-attempt1-bad-flag.log): two earlier attempts.
- [trace-before.txt](trace-before.txt) and [trace-after.txt](trace-after.txt): the runs with `main` and with the fix as pasted in the PR, with steps 1 to 6, the journal and the restore.
- [unit-core-admin.txt](unit-core-admin.txt), [unit-core-admin-full.txt](unit-core-admin-full.txt) and [unit-client.txt](unit-client.txt): the unit test output.
- [unit-core-admin-main.log](unit-core-admin-main.log) and [unit-core-admin-fix.log](unit-core-admin-fix.log): the full runs of `api_admin.py` and `api.py` on main and with the fix.
- [failed-core-admin-main.txt](failed-core-admin-main.txt) and [failed-core-admin-fix.txt](failed-core-admin-fix.txt): the failures of those runs, 36 on main and 34 with the fix. The two extra failures on main are the new tests.
- [rpm-build.log](rpm-build.log): the build of the package with the fix.
- [0001-api-admin-allow-empty-payload-firewall-notes-Set.patch](0001-api-admin-allow-empty-payload-firewall-notes-Set.patch): the fix as tested.

<!-- models: QubesOS/qubes-issues#11400 -->
## Models used for each step of QubesOS/qubes-issues#11400

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution.json) |
| verification | unknown (attribution.json) |
| review | unknown for earlier steps (attribution.json); this rework: GPT 6.3 Astra (council round 1 plan critic, rounds 2-3 cut and reader) |
| text | Claude Opus 5.5 (prose_writer.py, writer gate; Fable 5.2 access constrained), cuts by GPT 6.3 Astra, fix-sentence and semicolon splits by Claude Opus 5.5 |
| kind judgement | unknown for the original tag; kept [bug:mid] in this rework (Claude Opus 5.5) |
<!-- /models: QubesOS/qubes-issues#11400 -->

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.
