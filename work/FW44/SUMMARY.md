# FW44: empty firewall rule list rejected on core-admin `main` (Qubes 4.4)

**Verdict: real bug (a regression on `main` that isn't in release4.3). It isn't intended, it isn't reported, and no fix is open upstream.**
Priority verdict: `[bug:mid]` (qubes-issues "Bug report (Markdown template)", P: default). The reasons are under "Priority" below.

## What breaks
core-admin `main` commit 0843cf91 ("Use correct internal exception", PR QubesOS/qubes-core-admin#751, merged 2026-05-05, Fixes qubes-issues#10345) declares `admin.vm.firewall.Set` and `admin.vm.notes.Set` with `wants_payload=True`. `qubes/api/__init__.py` then raises `ProtocolError("expected payload")` on an empty payload. An empty payload is valid for both methods:
- firewall.Set with no lines means an empty rule list, i.e. drop all traffic. The client sends this when the last rule is deleted, when a qube with no rules is cloned, and when a backup of such a qube is restored.
- notes.Set with no payload means empty notes. `qvm-notes --delete` sends this, and so does Qube Manager's settings Notes tab when it is emptied (source reading only), and restore of a qube whose notes are empty.

Intent check: the PR #751 discussion never mentions the firewall or notes. In PR #881 the same author wrote that a method must not use `wants_payload=True` "to allow empty value such as `b""`". `admin.vm.feature.Set` and `admin.vm.property.Set` use `wants_payload=None` for exactly this. The handlers themselves still accept an empty payload, as they did on 4.3. So the rejection is a side effect, not a design decision.

core-admin-client `main` (9bd168a0) is unchanged here: `save_rules()` still sends `b''` for an empty list. A new client test, `test_022_del_last_rule`, passes on client main and shows it (`unit-client.txt`). The fix belongs in core-admin.

Upstream search (12 Dec): there is no issue or PR about it. Searches covered "expected payload", firewall.Set empty, qvm-notes delete and the qvm-firewall del issues. Of the 67 open core-admin PRs, none touch it. core-admin `main` and `main-staging` both still have `wants_payload=True` (d6f47cb4).

## Evidence
| Tier | What | Result | File |
|---|---|---|---|
| unit (pytest) | new `test_580a_firewall_set_empty` plus an empty-note case on release4.3 271eeb6a / main d6f47cb4 / main+fix 00b00ed5 | pass / FAIL `expected payload` / pass | `unit-core-admin.txt` |
| unit | full `api_admin.py` + `api.py`, main vs fix | only the 2 new cases differ; 34 device tests fail on both because the host lacks the testclass entry point | `unit-core-admin-full.txt`, `failed-*.txt` (AWS) |
| unit | client main `test_022_del_last_rule` (expects payload `b''`) | pass | `unit-client.txt` |
| live, nested lab (e2e1 lab3, Qubes 4.3.2, Xen 4.19.6, KSM off in dom0), only `qubes-core-dom0` swapped | stock 4.3.53 / main RPM l1d6f47cb4 / main+fix RPM fw44fix | see the table below | `proof/live-run.log`, `proof/live-restore.log`, `proof/restore-check.txt` |

| Scenario | 4.3.53 | main d6f47cb4 | main + fix |
|---|---|---|---|
| `qvm-firewall Q reset; del --rule-no 0` | ok, empty list | `ProtocolError: expected payload`, list stays `action=accept` | ok, empty list |
| `qubesd-query -e dom0 admin.vm.firewall.Set Q` | `0` | `2 ProtocolError expected payload` | `0` |
| `qvm-notes --force --delete Q` | cleared | `expected payload`, notes kept | cleared |
| `qvm-clone` of a qube with an empty list | (not run) | exit 1, but the clone is left behind with `action=accept` | ok, clone has an empty list |
| restore of a 4.3 backup of that qube | (backup made here) | "Failed to set firewall/notes", exit 0, restored qube has `action=accept` | restored qube has an empty list |
| deleting a non-last rule; bad-rule payload | ok; rejected | ok; rejected | ok; rejected |

The bad-rule payload gets an empty response with an "unhandled exception" in the journal on all three builds. That is a separate, older behaviour and is not part of this report.

## Who hits it
`qvm-firewall del` of the last rule, from CLI users and scripts. qusal `qvm-wireguard` (ben-grande/qusal@ec65bd82, lines 39-41 and 73-79) runs `reset` and then `del --rule-no 0` under `set -e`. On 4.4 it exits right after the reset, so the qube is left paused with the firewall at accept-all. The same applies to `qvm-notes --delete` and to clearing notes in Qube Manager settings (source reading only), and to `qvm-clone` and `qvm-backup-restore` of qubes with an empty rule list. In those last two cases the new qube silently ends up with accept-all. Qube Manager's firewall tab always writes at least one rule, so it is not affected. The Salt `qvm.firewall` state was not checked in detail.

## Priority
I rate it mid, not low. It is a regression in the next release. It breaks a documented CLI option (`qvm-notes --delete`) and a basic `qvm-firewall` operation. For clone and restore it fails open: a block-all qube becomes accept-all, with only a log line. Arguments for low: 4.4 isn't released, an empty rule list is uncommon (most people use `netvm=none` to cut a qube off), and the clone/restore cases need such a qube. A judge may reasonably pick low, which means the Minor template and `[bug:low]`. It is not `sec`: there is no attacker, and only the dom0 user's own actions are involved.

## Fix
Change `wants_payload=True` to `wants_payload=None` for both methods (2 lines), plus the 2 unit tests. The commit is 00b00ed5 on top of d6f47cb4, unsigned, author faycalbaklouti noreply. It is exported as `0001-api-admin-allow-empty-payload-firewall-notes-Set.patch`. `black -l 80 --check` is clean. The fix was tested end to end as an RPM built with the same recipe as L1 (`build-fix.sh`), sha256 5ebdc5b1..., with a before/after and regression run on the nested lab.

Not covered: bare metal (perf2bm's LOCK queue was about 15 deep, so the run was cancelled there before it took the lock and the throwaway qubes were removed). The client was not upgraded to main (its code for these calls is identical). There is no GUI run of the Qube Manager notes path. The Salt state was not checked.

## Hygiene
Lab3 dom0: every swap was under `flock /root/e2e/LOCK` plus `/root/completion-20261212/LOCK`, logged in `/root/e2e/SWAP.log`, and restored to 4.3.53 with `rpm -V` clean after each run. Throwaway qubes `e2e-fw44-*` were removed (all five removed, backup dir deleted). perf2bm: the qubes were created and removed, and nothing was swapped. Nothing was posted.

## Drafts
- `issue.md`: qubes-issues, "Bug report (Markdown template)", title ending `[bug:mid]`.
- `pr-body.md`: QubesOS/qubes-core-admin PR, title `api/admin: allow an empty payload for firewall.Set and notes.Set [bug:mid]`.
- `commit-msg.txt`, the `.patch`, and `fix-admin.diff` (AWS).
The placeholders `<ISSUE>`, `<PR>` and `<PROOF_URL>` still need filling. Both drafts still need the independent clarity judgement.
