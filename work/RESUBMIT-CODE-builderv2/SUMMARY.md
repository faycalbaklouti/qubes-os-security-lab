# RESUBMIT-CODE-builderv2: summary

Lane RESUBMIT-CODE-builderv2, 14 and 15 Dec 2026. Task: bring our open PR https://github.com/QubesOS/qubes-builderv2/pull/274 in line with the rules of 14 Dec, as its code author.

| PR | keep or rewrite | `git diff --shortstat 12fc331` before and after | tests | proof | queue item |
|---|---|---|---|---|---|
| [QubesOS/qubes-builderv2#274](https://github.com/QubesOS/qubes-builderv2/pull/274) | rewrite, smaller: the fix stays in `QubesExecutor.copy_out()`; container-executor changes, the symlink validator and the mock-based tests are gone | before (`dc43204`): `3 files changed, 152 insertions(+), 32 deletions(-)`; after (`96b93562`, tree `e3435757`): `2 files changed, 58 insertions(+), 11 deletions(-)` | two tests with a real disposable in `tests/test_executors.py`: three arms each on Qubes OS 4.3.2 (extra entry: main FAILED, change PASSED, reverted FAILED; unwritable destination: main PASSED, change PASSED, change without its `except` branch FAILED); CI's lint jobs same on main and the change; CI's pytest targets: `main` plus the tests 200 passed and 1 failed (the new test), the change 201 passed | live Qubes OS 4.3.2: fetch scenario (stock and reverted poisoned, change clean), normal copy-outs and error cases, component build on stock and with the change; `proof-for-publish/QubesOS__qubes-builderv2__copy-out-isolation-r2/` | `JUDGE-QUEUE/items/RESUBMIT-CODE-builderv2-274.json` (kind `pr-revision`) |

## Decision

Rewrite, smaller (`PR-274/DECISION.md`). The demonstrated problem and the PR's idea stay: a compromised fetch disposable can add entries next to the requested one, so unpack into an empty directory and keep only the requested entry. The owner of that state is `QubesExecutor.copy_out()`, shared by the Linux and Windows Qubes executors. Everything else the PR did is gone: the container executor's staging, replace-instead-of-merge and symlink refusal (no boundary there, containers run privileged; tracker note 1), the 30-line symlink validator next to `qfile-unpacker`'s own check, the changed removal order, the received names in the error message, and the two mock-based tests.

## Council record

`/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-CODE-builderv2-274/` (also `/srv/lanes/council/RESUBMIT-CODE-builderv2-274/` on the lane host):
COUNCIL-ROWS

## Who wrote what

- Claude Fable 5.2 (14 Dec, sessions 1 to 3): `DECISION.md`, `PLAN.md` up to its "Choice" section, `CONTEXT.md` (the last by Claude Opus 5.5 after a route fallback at 22:06 UTC), the first lab harness (`harness/dom0-setup.sh`, `tpl-setup.sh`, `dvm-setup.sh`).
- Claude Opus 5.5 (15 Dec, sessions 4 and 5; the writer gate chose it while Fable 5.2 access is constrained, and the session ran on the direct and the gateway route of the same model): the code, both tests and the commit message, the round-1 to round-4 responses, `FACTS.md`, `push.md`, `TRACKER-NOTES.md`, the proof README and logs, every lab run, this summary and the queue item. Nothing in this lane was written by a Gemini model; Gemini 4 Neon and Gemini 4 Carbon only critiqued in the council.
- Not kept from the first version (Claude Opus 5.5 and Gemini 4 Neon, 12 Dec): its code and tests. Two lines of the new code read like lines in it (the `TemporaryDirectory` line the plan names, the final `os.rename()`); they were typed again.

## Tracker notes (not for a PR)

`PR-274/TRACKER-NOTES.md`: (1) the container executor merges into an existing copy-out destination and keeps symlinks as they are; (2) a filesystem error during copy-out leaves the disposable running, on `main` already (shown live with a 0555 directory copied out twice). Neither crosses a boundary; both stay in the tracker.

## Lab

Private Qubes OS 4.3.2 lab `rcbv2` on the KVM host, dom0 boot_id `0a7be1b7-25d2-4704-ae34-8c58e491aa57` (qubes-core-dom0 4.3.53, Xen 4.19.6). Builder qube `work-qubesos`, disposable template `qubes-builder-dvm` and template `builder-tpl` were created for this lane. All of them lived only in the lab's disk overlay. The lab was removed at 17:02 UTC on 15 Dec (QEMU quit, overlay and lab directory deleted, base image untouched; the host then counted 2 of 5 private labs). Every lab log was copied to `lab-logs/` first.

STATUS: see `STATUS`.
