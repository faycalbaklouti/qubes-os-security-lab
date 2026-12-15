# EXP-U27-expire-after-suspend-pr: held pending the user's decision on submissions

Status: **held**. The orchestrator's hold (received 14 Dec about 10:15 UTC; the user is deciding whether to stop
submissions) stops all posting. Nothing was cloned, signed, pushed or opened. Every gate this judge could run without a
public action passed. If the user says to continue, a later judge can post the title and body below unchanged after the
steps at the end.

Judge: JQ-EXP-U27-ver, senpi child st_01a27402 (anthropic/claude-opus-5-5), 2026-12-14T10:21Z. I did not write the commit or the planned text.

## Priority call: [sec:low] (agrees with the verifier)

- Grounds:
  - Who: software in a qube that the user restricts with firewall rules and that holds a temporary "Allow full access for
    N min" rule. It controls only its own traffic.
  - What it gets: after a suspend, the firewall qube keeps that rule for the time it had left at sleep, while dom0
    (`qvm-firewall list`) shows it as ended. During that window the qube reaches destinations the shown rules forbid.
  - Setup: the default one (Qube Settings plus a lid-close suspend).
  - Demonstrated: live, with captures upstream of the firewall qube, in three arms (stock, patched, stock again).
  - The Qubes docs ("Data leaks") say the firewall "can fully protect against leaks of type 3" (unintentional leaks by
    non-malicious software). The window breaks that guarantee and hides it, which meets the `sec` bar as the
    documented firewall promise. It is not QSB material: the same page says the firewall is not a leak barrier against
    malicious software.
- Why not `mid`:
  - The window is bounded by what was left of the rule (5 minutes by default).
  - It needs a suspend while a temporary rule is active.
  - The qube gets no more open time than the user granted, only later.
- Why not `bug`: the stated guarantee fails in the default setup and dom0 shows a false state, so the user can't notice.
- A second-family (Gemini) review of kind and priority was not done: the brief forbade subagents. The verifier (Fable
  family) and this judge (Opus) agree. The orchestrator decides whether that review is still required.

## Duplicate decision: none (checked 10:1x UTC, read-only)

- GitHub search, open and closed, found nothing that covers the suspend case:
  - QubesOS/qubes-core-admin pull requests: "suspend firewall", "expire firewall", "SuspendPost", "resume firewall".
  - QubesOS/qubes-issues: "suspend firewall expire", "suspend \"full access\"", "resume temporary firewall rule",
    "sleep firewall expire".
- Related items, none of which covers it:
  - #1173 (2015, the origin of today's timer).
  - core-admin#193 (2018, "Fix removing expired firewall rules").
  - core-admin#678 (2025, slower resume of sys-net and sys-usb).
  - core-admin#921 (open draft; its 11 files don't include `qubes/api/internal.py`).
  - Our own #999 / qubes-issues#11319 (qubesd restart, not suspend). The new test fails on #999's head, and the PR text
    says the two are independent.
- Our 22 open core-admin PRs: none touches this.
- `docs/submissions.md` in the tracker (main): no entry for this fix.

## Freshness

- `main` is still e4f81ba1, the commit's parent (compare e4f81ba1...main is identical).
- #999 is open, CHANGES_REQUESTED, head cbb0d313 (unchanged).
- `git apply --check` is clean on `main`, v4.3.53 (offset -39) and `release4.3` (offset -29).

## Maintainer-view review of the commit

Pass, no change requested. The line-by-line notes are in `/srv/qubes-lab/runs/completion-20261212/JQ-EXP-U27-ver/st_01a27402/review-commit.md`. In short:

- It uses only the public `Firewall.save()` and works in either merge order with #999.
- It selects qubes with the same two `isinstance` lines as the neighbouring loops.
- Its `broad-except` matches `suspend_pre` (main line 378) and is justified: one broken `firewall.xml` must not leave
  every qube paused, and this was checked live.
- The test-helper fix replaces a `getattr` in production code.
- Nits that are not worth revising tested code: the redundant `str(e)`, and the stale timer rewriting the same rules
  once.

## Clarity judgement (applied)

The verifier's draft had about 600 visible words and six folds. The final text has 250 visible words and four folds.

- Lead: what breaks and the security grounds come first.
- Middle: one paragraph on the cause and the change, plus the relation to #999.
- Results: a 3-row table for stock, with this commit, and stock again.
- One line each for:
  - the 21 packets that still pass with the fix until the resumed firewall qube applies the update (30 s, in a nested
    lab that resumes slowly);
  - what still works, naming that two checks ran with the earlier form of the hook;
  - the unit test that fails on `main` and passes with the fix;
  - the proof link;
  - untested scope (real hardware), plus the wall-clock step this doesn't cover.
- Folds:
  - The two stock runs share one fold.
  - The "Package swaps" fold was dropped: each run summary already names its package and the `internal.py` sha256,
    and the swap log stays one link away.
- Scrubbed from the traces:
  - lab host names (`e2e1`, `lab-u27v`, `u27v`), now "lab A" and "lab B";
  - internal EC2 host names (`ip-172-31-...`);
  - an internal container image name and `/srv/...` paths;
  - lab qube names (`e2e-u27v-*`), now `test-*`.
- Removed one unproven claim, "cherry-picks cleanly onto release4.3", and replaced it with the checked "Applies cleanly
  to `release4.3`".

## Final title

`api/internal: drop expired firewall rules on resume [sec:low]` (62 characters)
File: `/srv/qubes-lab/runs/completion-20261212/JQ-EXP-U27-ver/st_01a27402/final/pr-title.txt`, sha256 `559d8ce9bd80f83760140d4e11a79a53d9c10e9935ed4973201fd191b4906142`.

## Final body

- Visible words: **250** (visible = text above the first <details> (the whole text when there is no fold); link URLs and table rules removed; tokens that contain a letter or digit; the disclosure line counts).
- Four folds, 27305 characters in total; the last line is "Written with AI assistance.".
- File: `/srv/qubes-lab/runs/completion-20261212/JQ-EXP-U27-ver/st_01a27402/final/pr-body.md`, sha256 `202c344620a14661f13e7447dce734e3355bdcefa5a0d03b707691654b72a59d`. Post that file unchanged.
- A copy of the visible part, for reading here:

~~~~markdown
After a suspend, the firewall qube keeps a temporary rule ("Allow full access for N min" in Qube Settings) for the time it had left before sleeping, while `qvm-firewall list` already shows it as ended. Software in that qube, which controls only its own traffic, then reaches destinations the shown rules forbid, with default settings, although the [docs](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html) say the firewall fully stops unintentional leaks. Low priority: the qube gets no extra open time, only later.

The expiry timer uses `loop.call_later()`, whose clock stops during suspend. Before resuming the qubes, `internal.SuspendPost` now calls `Firewall.save()` for each qube with expiring rules, which drops expired rules, updates QubesDB and re-arms the timer. Independent of #999; either can merge first.

Tested on nested Qubes OS 4.3.2, about 4 minutes of S3, capture upstream of the firewall qube:

| `qubes-core-dom0` | Rule left the firewall qube's QubesDB | Forbidden packets that got through |
|---|---|---|
| 4.3.53 | 191 s after wake-up | 1829 UDP, 366 SYN |
| 4.3.53 + this commit | 0.9 s after wake-up | 17 UDP, 4 SYN |
| 4.3.53 again | 187 s after wake-up | 417 UDP, 83 SYN |

With the fix, those 21 passed until the resumed firewall qube applied the update (30 s; this nested lab resumes slowly). Still working: expiry without suspend, a still-valid rule, an 82-rule client, an unparsable `firewall.xml` (warning only); two ran with an earlier form of the hook. The new unit test fails on `main`, passes with the fix. Full logs: [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/README.md)

Not tested on real hardware; a wall-clock step isn't covered. Applies cleanly to `release4.3`.

Written with AI assistance.
~~~~

## To post later (the full brief's steps)

1. Re-check the following, and hold again if any of them changed:
   - #999's state: if it has merged, the hunk applies on its head cbb0d313 and the PR text needs no change.
   - Whether `main` moved: `git apply --check` again.
   - Duplicates: repeat the searches above and `docs/submissions.md`.
   - Any new maintainer steer.
2. Shallow-clone qubes-core-admin `main` under `/tmp/opencode/<judge>/` (under 20 MB). Apply
   `/srv/qubes-lab/runs/completion-20261212/EXP-U27-ver/finding-01/patch/0001-api-internal-drop-expired-firewall-rules-on-resume.patch` with `git am` (or fetch
   branch `f1-main` from the bundle next to it). Sign with C639016166787AC6, keeping the message and the author
   `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, then check that the signed commit's tree
   equals d66a54e6's tree.
3. Push a topic branch to faycalbaklouti/qubes-core-admin and open the PR against `main` through the API, with the title
   and the body file above.
4. Verify through the API:
   - the title ends `[sec:low]`;
   - the last line is "Written with AI assistance.";
   - the commit shows as verified;
   - the `policy/qubesos/code-signing` status.
   Then log with `log_action.sh` and delete the clone.

## Queue bookkeeping

I claimed this item at 10:08 UTC (mkdir). Someone else removed that claim dir before 10:20 UTC, and a second judge
session on this lane re-claimed the item at 10:20:40 UTC. I did not touch its claim or its files.

held until EXP-U27-PR-GEMINI-REVIEW confirms the kind and priority; then post the final texts unchanged
