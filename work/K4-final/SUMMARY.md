# K4: final kits for split-ssh (issue + PR) and pdf-converter (issue only). Nothing posted.

| Kit | Status | Live evidence (bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 KSM off) |
|---|---|---|
| split-ssh `.ssh-add-option` ignored under SELinux | READY (issue + PR, no title tag) | Issue reproducer run as written: shipped 1.1.0 keeps the `-t 30` key after 40 s + 1 AVC; fixed RPM: "The agent has no identities." + no AVC. Client view after a vault boot: shipped signs with `-c`/`-t`/`-h` keys (3 AVCs); fixed refuses `-c`/`-h`, `-t 30` signs at 17 s, gone at 74 s, 0 AVCs. Regression (reload, plain key after vault restart, list, hand-run tests.py checks) all pass. |
| pdf-converter `--password` needs qpdf | READY (issue only, `[low priority]`) | Shipped 2.2.1 on a clone of the default template: `[Errno 2] No such file or directory: 'qpdf'`, 0/1. Same command after installing qpdf: 1/1, output encrypted with the same password. Main 7ea66b6 + `Requires: qpdf`: 1/1. Plain PDF converts in all three. |

Repo tests: split-ssh `tests/splitssh` are dom0 `qubes.tests.extra` integration tests (need the qubes.tests runner with qubesd stopped), so not container-runnable and not run through the runner; every check was run by hand on the patched vault/client (all PASS). shellcheck 0.11.0 clean before/after.

Two runs were hit by qubesd restarts from other lanes (logs kept, marked, rerun).

Files (AWS `/srv/qubes-lab/runs/completion-20261212/K4-final/`):
- `kits/split-ssh/`: `issue-title.txt`, `issue.md`, `pr-title.txt`, `pr.md`, `commit-msg.txt`, `patch/0001-start-agent-read-.ssh-add-option-without-a-r-test.patch` (on upstream b7082e9, author faycalbaklouti noreply, unsigned)
- `kits/pdf/`: `title.txt`, `issue.md`
- `proof/QubesOS__qubes-app-linux-split-ssh__selinux-option-files/`, `proof/QubesOS__qubes-app-linux-pdf-converter__password-needs-qpdf/` (README, traces, raw logs, scripts, build, hashes)
- Placeholders to fill at submission: `<PROOF_URL>`, `<PR_URL>` (split-ssh issue), `<ISSUE>` (PR body and commit message).

Cleanup: all `e2e-k4-*` qubes, LVs and the dom0 policy file removed and verified. J4's queued waiter (run3b, superseded) was stopped; J4's `cleanup.sh` is queued under `flock /root/e2e/LOCK` (`/root/e2e/K4/j4-cleanup-locked.sh`, log `/root/e2e/K4/j4-cleanup.log`), which writes `/root/e2e/J4/DONE` when the three `e2e-j4-*` qubes are gone.
