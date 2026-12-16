# core-admin main: empty payload rejected by admin.vm.firewall.Set and admin.vm.notes.Set

On core-admin `main` (d6f47cb4, Qubes 4.4 development), qubesd answers an empty payload for
`admin.vm.firewall.Set` and `admin.vm.notes.Set` with `ProtocolError: expected payload`. An empty payload is a valid
request for both (an empty rule list, empty notes). Cause: both methods are declared with `wants_payload=True` since
0843cf91 (QubesOS/qubes-core-admin#751). The fix sets `wants_payload=None` (2 lines) and adds 2 unit tests.

## Environment
- Nested Qubes OS 4.3.2 lab (KVM on AWS), Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, KSM off in dom0.
- Only `qubes-core-dom0` was swapped: stock 4.3.53, then an RPM built from `main` d6f47cb4
  (`4.4.1-1.l1d6f47cb4`), then the same plus the fix (`4.4.1-1.fw44fix`, sha256 5ebdc5b1f2a8680ecb732b1b3dd64544be92741a9bc2068f54afe612b4b1cbf6,
  source: `SOURCE_COMMIT`). The client stayed at `python3-qubesadmin` / `qubes-core-admin-client` 4.3.36; its code for
  these calls is the same on client `main` (9bd168a0).
- dom0 was restored to 4.3.53 after the runs (`rpm -V` clean). Throwaway qubes `e2e-fw44-*` were removed.

## Result

| Scenario | 4.3.53 | main d6f47cb4 | main + fix |
|---|---|---|---|
| `qvm-firewall Q reset; qvm-firewall Q del --rule-no 0` | empty list | `ProtocolError: expected payload`, list stays `action=accept` | empty list |
| `qubesd-query -e dom0 admin.vm.firewall.Set Q` | `0` | `2 ProtocolError expected payload` | `0` |
| `qvm-notes --force --delete Q` | cleared | `expected payload`, notes kept | cleared |
| `qvm-clone` of a qube with an empty list | (not run) | exit 1, clone left with `action=accept` | clone has an empty list |
| restore of a 4.3 backup of that qube | (backup made here) | "Failed to set firewall/notes", exit 0, restored qube has `action=accept` | restored qube has an empty list |
| delete a non-last rule; send a bad rule | works; rejected | works; rejected | works; rejected |

Unit tests: `test_580a_firewall_set_empty` and the empty-note case in `test_notes_set` pass on release4.3 (271eeb6a),
fail on `main` with `expected payload`, pass with the fix. Full `api_admin.py` + `api.py`: only those two differ;
34 device tests fail on both because the test host lacks the `testclass` device entry point.
Client `main`: new `test_022_del_last_rule` (expects payload `b''`) passes.

## Not covered
- Real hardware (nested lab only).
- Qube Manager's Notes tab (it calls `set_notes("")`; read from source, not run).
- The Salt `qvm.firewall` state.
- qusal `qvm-wireguard` (does `reset` then `del --rule-no 0` under `set -eu`; read from source, not run).
- Network traffic: the test qube had no netvm, so the accept rule after clone/restore is shown in the rule list only.

## Files
- `arm-stock.txt`, `arm-main.txt`, `arm-fix.txt`: steps 1-6 per build. Their step 7 used a wrong restore command line
  (usage error) and its "restored as: <none>" line is a name-match bug in the test script, not in Qubes.
- `restore-main-fix.txt`: the restore rerun with the correct command, main and main + fix.
- `restore-check.txt`: rules of the source and the two restored qubes, read afterwards on 4.3.53.
- `live-run.log`, `live-restore.log`, `live-run0-first-attempt.log`, `live-restore-attempt1-bad-flag.log`: raw run logs
  (the last two are earlier attempts kept for completeness).
- `trace-before.txt`, `trace-after.txt`: the main and main + fix runs as pasted in the PR (steps 1-6, journal, restore).
- `unit-core-admin.txt`, `unit-core-admin-full.txt`, `unit-client.txt`: unit test output.
- `unit-core-admin-main.log`, `unit-core-admin-fix.log`, `failed-core-admin-*.txt`: full `api_admin.py` + `api.py` runs on main and main + fix (36 vs 34 failures; the two extra on main are the new tests).
- `0001-api-admin-allow-empty-payload-firewall-notes-Set.patch`: the fix as tested.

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
