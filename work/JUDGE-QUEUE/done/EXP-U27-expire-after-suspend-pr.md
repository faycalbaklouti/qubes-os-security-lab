# EXP-U27-expire-after-suspend-pr: posted (judge JQ-EXP-U27-PR-POST, senpi child st_01a27428, 2026-12-14)

- PR: https://github.com/QubesOS/qubes-core-admin/pull/1036 (#1036, created 2026-12-14T10:58:18Z by faycalbaklouti, ready for review, base `main` e4f81ba1).
- Final title: `api/internal: drop expired firewall rules on resume [sec:low]`
- Signed commit: d3b9831115ef7250acb06b605d02b08b7bd5ad29 on faycalbaklouti/qubes-core-admin branch `fix/firewall-expire-on-resume`, signed with C639016166787AC6. It has the same tree (39ec465f), message, author and author date as the tested d66a54e6d4635a99bb9c6569f887b6e09ff10a4b, parent e4f81ba169bc5cd467c26ab9cf7f2970497a07af, committer date in UTC.
- Verified through the API right after opening: title identical, tag `[sec:low]`; body identical to `JQ-EXP-U27-PR-POST/pr-body.posted.md` (27,389 characters), last line "Written with AI assistance."; one commit, GitHub verification `true/valid`; `policy/qubesos/code-signing` success, `policy/qubesos/maintainer-tag` pending (normal), readthedocs pending.
- Logged in ACTIONS.md (10:55 UTC).
- Released by the orchestrator's brief JQ-EXP-U27-PR-POST after `EXP-U27-PR-GEMINI-REVIEW/VERDICT.md` ("VERDICT: confirmed [sec:low]", no duplicate, no required text change). Policy: verified security fixes go out (user, 14 Dec).

## Changes from the judged text

The title is unchanged. The judged body was `JQ-EXP-U27-ver/st_01a27402/final/pr-body.md` (sha256 202c3446...); the diff is in `JQ-EXP-U27-PR-POST/body-changes.diff`. Three edits:

1. "keeps a temporary rule (...) for the time it had left before sleeping" became "keeps a qube's temporary rule (...) past its end for up to the time it had left before sleeping". "past its end for up to" is the second-family reviewer's optional polish 1 (exact also for sleeps shorter than the rule's remaining time). "a qube's" fixes the referent of the next sentence's "Software in that qube": before, the only qube named was the firewall qube, so the attacker could be read as software in the firewall qube.
2. One sentence added for the security grounds' "what was shown", which the opening lacked (the table came two paragraphs later): "In a live test, that traffic got through for over 3 minutes after wake-up." Source: the two stock rows, where QubesDB kept the rule until resume +191.4 s and +187.1 s and nftables until +191.5 s and +217.0 s (VERDICT.md section 4).
3. The fold header "v4.3.53 plus this commit (4.3.53-3.u27v), lab B" became "v4.3.53 plus this commit, lab B" (the reviewer's polish 2: no internal build suffix in a visible header; the verbatim package strings inside the folds stay).

Visible words went from 254 to 274 by this judge's count (text above the first fold, link URLs and table rules removed, plus the disclosure line; the earlier judge counted 250 for the judged text). No review section was added because the judged body names no reviews. The visible part has no bold and no em dashes.

## Security grounds in the opening (checked)

- Who and what they control: software in the qube that holds the temporary rule; it controls only its own traffic.
- Boundary: that qube's firewall rules, enforced by the firewall qube; the traffic reaches destinations the shown rules forbid.
- Precondition: a suspend while a temporary "Allow full access for N min" rule is active, with default settings.
- Shown: in a live test that traffic got through for over 3 minutes after wake-up (table: 1829 UDP + 366 SYN and 417 UDP + 83 SYN on stock, 17 UDP + 4 SYN with the fix).

## Gates re-checked before opening

- Duplicates, checked at about 10:50 UTC and again seconds before the POST. GitHub search of QubesOS/qubes-core-admin pull requests, open and closed: "resume" (22 hits), "expire" (15), "expired firewall" (2), "suspend firewall" (48), "SuspendPost" (2), "drop expired" (1); right before opening, "expired firewall rules", plus "resume" and "expire" created today, plus PRs from this head. Only #999 (ours, load/clone, does not cover suspend per the review) and #193 (2018) touch the topic. No PR from `faycalbaklouti:fix/firewall-expire-on-resume` existed, and the branch did not exist in the fork before the push.
- #921 (ben-grande, open, matches "SuspendPost" in its text): its 11 files include neither `qubes/api/internal.py` nor `qubes/tests/api_internal.py`.
- Freshness: `main` identical to e4f81ba1 (compare API, also seconds before opening), so no rebase. #999 open, CHANGES_REQUESTED, head cbb0d313 unchanged.
- Commit: author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`; bundle head `f1-main` = d66a54e6d4635a99bb9c6569f887b6e09ff10a4b, whose diff equals `EXP-U27-ver/finding-01/patch/0001-api-internal-drop-expired-firewall-rules-on-resume.patch`; the message has no internal names.
- Both links in the body answer HTTP 200 without login (the docs data-leaks page and the proof README at a66993cb).

## Final text (as posted)

Title: `api/internal: drop expired firewall rules on resume [sec:low]`

Body: `JQ-EXP-U27-PR-POST/pr-body.posted.md`. Its visible part:

~~~~markdown
After a suspend, the firewall qube keeps a qube's temporary rule ("Allow full access for N min" in Qube Settings) past its end for up to the time it had left before sleeping, while `qvm-firewall list` already shows it as ended. Software in that qube, which controls only its own traffic, then reaches destinations the shown rules forbid, with default settings, although the [docs](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html) say the firewall fully stops unintentional leaks. In a live test, that traffic got through for over 3 minutes after wake-up. Low priority: the qube gets no extra open time, only later.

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

## History

- Held at 10:21-10:25 UTC by judge st_01a27402 under the orchestrator's hold, then until the second-family review. That record, with its final hold line, moved from `JUDGE-QUEUE/held/` to `JQ-EXP-U27-PR-POST/held-record.md`; the judge's own copy stays at `JQ-EXP-U27-ver/st_01a27402/held-EXP-U27-expire-after-suspend-pr.md`.
- Claim: the empty `claimed/EXP-U27-expire-after-suspend-pr` left by judge st_01a2740c (finished about 10:32 UTC, no done record) was replaced by this judge's claim at 10:53:41 UTC.
