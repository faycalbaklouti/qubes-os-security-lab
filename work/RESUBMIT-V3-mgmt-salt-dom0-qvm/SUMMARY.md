# SUMMARY: RESUBMIT-V3-mgmt-salt-dom0-qvm

skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication 2026-12-16T06:07Z (no compaction in this lane)
guide read: qubes-mgmt-salt-dom0-qvm 2026-12-16T06:07Z

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#43](https://github.com/QubesOS/qubes-mgmt-salt-dom0-qvm/pull/43) | rewrite (the old patch was by Gemini 4 Neon; same behaviour, `__opts__['test']` instead of `.get`) | 1 (`54b10f4`, tree `65339009`; the repository has no automated tests, so there is no test commit) | 1 file, +16/-10 before and after | e2e on a Qubes OS 4.3.2 dom0: stock changes the qube in 3/3 dry runs, patched in 0/3, stock reinstalled in 3/3; patched normal runs apply all 4 states | `proof-for-publish/QubesOS__qubes-mgmt-salt-dom0-qvm__pr-43-test-mode/` | `JUDGE-QUEUE/items/RESUBMIT-V3-mgmt-salt-dom0-qvm-PR-43.json` (pr-revision) |

## Duplicate check

Our only PR in this repository is #43 itself (tracker docs/submissions.md line 118). No other open PR or item covers qubes-issues#9279. The earlier item `EXP-U17-ver-04-...` is the one that opened #43 (done/). Nothing new is filed.

## Councils

| item | round | kind | critic (actual) | result |
|---|---|---|---|---|
| RESUBMIT-V3-mgmt-salt-dom0-qvm-PR-43 | 1 | plan | GPT 6.3 Astra | 4 blocking, all accepted (RESPONSES.md) |
| RESUBMIT-V3-mgmt-salt-dom0-qvm-PR-43 | 2 | patch | Claude Opus 5.5 (Astra empty, Gemini 4 Neon timed out) | 1 blocking (signing) rejected because the judge signs; commit-message wording fixed. Same family as the author, so not counted as the cross-family code review |
| RESUBMIT-V3-mgmt-salt-dom0-qvm-PR-43 | 3 | shape | Gemini 4 Neon | clean, ship, tree 65339009055818925b67394832acd5e64028e660 |
| RESUBMIT-V3-mgmt-salt-dom0-qvm-PR-43-body | 1 | prose (body + title) | GPT 6.3 Astra (body), Gemini 4 Neon (title) | clean; cut text taken, one skimmable sentence deleted, nothing restored |

`git diff --shortstat origin/main`: 1 file changed, 16 insertions(+), 10 deletions(-), on the old head and after every round.

## Mechanical checks

- style-check commit-msg: 0 failures, 0 warnings.
- style-check shape (`--git`, base origin/main): 0 failures, 0 warnings, 26 changed non-test lines.
- style-check pr-body with title: 0 failures, 1 WARN. W11 on "Both `qvm.prefs` and `qvm.devices` report `Result: None`.": kept, because the two state names and the output token are what a maintainer greps for, and the sentence has no other identifier.
- style-check issue on the proof README: 0 failures, 0 warnings.
- check-ignore on every proof file: nothing ignored.

## End-to-end run

e2e1 lab2 dom0 (Qubes OS 4.3.2, python3-qubesadmin 4.3.36, salt 3007.15; KSM on at the KVM host, off in dom0), under /root/e2e/LOCK, every swap in /root/e2e/SWAP.log. Signed stock 4.3.8-1 versus the stock SRPM rebuilt with the patch (4.3.8-2.rv3testmode, Fedora 41 container), then the signed stock RPM reinstalled. Two runs were made. The first started the qube with default_dispvm already at None, so the prefs case couldn't show a change. The second (published) starts from default-dvm. After the run: stock installed, rpm -V clean, throwaway qube e2e-rv3qvm-work removed, LOCK released. No VM is left anywhere.

## Model record (this lane's transcript: 364 assistant messages, all anthropic/claude-opus-5-5, no refusal fallback)

| step | model |
|---|---|
| finding | Gemini 4 Carbon (EXP-U17, attribution.json) |
| verification (this run) | Claude Opus 5.5, this lane |
| code (this rewrite) | Claude Opus 5.5, this lane |
| text (body) | Claude Opus 5.5 via prose_writer.py, finalised by Claude Opus 5.5 |
| proof README, FACTS, DECISION, PLAN | Claude Opus 5.5, this lane |
| review | earlier judge Claude Opus 5.5 (self-report); council: GPT 6.3 Astra (plan), Claude Opus 5.5 (patch, same family), Gemini 4 Neon (shape), GPT 6.3 Astra and Gemini 4 Neon (prose) |
| kind judgement | [bug:mid], earlier judge Claude Opus 5.5 (self-report), kept |

## Tracker notes (non-security, code analysis only; no PR or issue under the 14 Dec stop)

1. `devices()` detach is broken on R4.3: it calls `DeviceAssignment(backend, port, devclass=...)`, and `DeviceAssignment.__init__(device, frontend_domain, options, mode)` in core-admin-client rejects that with `TypeError`. `DeviceAssignment.new(...)` or `VirtualDevice` plus a `DeviceAssignment` is needed, as attach does. It is not exercised in a run.
2. Dry-run reports for `qvm.prefs pcidevs` can over-report in two cases. A PCI ID listed twice in one value is predicted twice, while a real run skips the second via `DeviceAlreadyAssigned`. A device already assigned in a non-required mode is predicted as a change, while a real run skips it. The qube isn't changed either way. Found by code reading (council rounds 1 and 2), not run.
3. Direct module calls (`qubesctl qvm.prefs ... test=true`, the reproducer in qubes-issues#9279) still ignore `test=true` for every `qvm.*` function. That is why the PR says "Related to".
