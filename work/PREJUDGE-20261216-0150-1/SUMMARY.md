# PREJUDGE-20261216-0150-1: summary

Judge: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, every assistant message of this session; no fallback). Checked at 2026-12-16T02:01:11Z.

| Item | Decision | Reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-app-linux-split-gpg2-PR-43 ([QubesOS/qubes-app-linux-split-gpg2#43](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/43)) | hold | Every check passes except check 4: I couldn't check the model of the 15 Dec code lane (RESUBMIT-CODE-app-linux-split-gpg2), which wrote the shipped code, from its transcript. Its out.jsonl isn't on aws2, and lanes4 doesn't resolve from aws2 or the lab host. Fix: someone with lanes4 access confirms that the messages that wrote the three shipped files ran on Claude, then this item is re-judged unchanged. | body: 0 FAIL, 2 WARN (lead, W11); commit-msg x3: 0/0; shape: 0/0, tree cebb9a7e |

Full checker output: `style-check-PR-43.txt` in this folder. Verdict: `JUDGE-QUEUE/verdicts/RESUBMIT-V3-app-linux-split-gpg2-PR-43.json`.

## Answers to the WARNs

- `lead` (the first sentence names `qubes.Gpg2`): fine. A `sec` lead names the attacker by the qrexec service its policy grants (D4.1), and it's the only identifier in the sentence.
- `W11` ("PKSIGN requires `s`, `c` or `a`."): fine. These are GnuPG's capability letters, which a maintainer checks against `gpg --with-colons`.

## What was checked, and how

- Live PR (anonymous API, 02:00Z): open, head `e1983c03`, base `c72f19ce`, no reviews, no inline comments, only the codecov bot. qubes-issues#11366 comes from the snapshot of 00:55Z (last updated 12 Dec): the live read hit the rate limit.
- Bundle: sha256 `e894c907` matches. Head `d7b8296d`, tree `cebb9a7e` = `tree_hash` = round 3 `TREE.txt`. The commits are a test that passes on `main`, then the fix, then a test that needs the fix. Author and committer are the noreply identity, with no trailers, and the messages match the as-committed files byte for byte.
- Unit suite on aws2 (GnuPG 2.4.4, Python 3.12.3): commit 1 28 OK, commit 2 28 OK. Commit 3 first gave 29 with one failure, `test_001_genkey` for ed448 ("No secret key"), a test this change doesn't touch. On rerun, `test_001_genkey` passed 3/3 on head and 3/3 on `main`, and the full suite on head passed. `test_015` fails on `main`. Logs are in `/srv/lanes/PREJUDGE-20261216-0150-1/work/arms/` on aws2.
- End-to-end package: `rsg2pr43b` was built from `13b6c335`, whose tree is `cebb9a7e`. Its server module sha256 `f7dd5dc5...` equals head's `splitgpg2/__init__.py`.
- Body: equals the cut text of prose round 1. The changes are the two restored security-grounds facts, the two deleted reader-skimmed sentences and the proof permalink. Every claim and log line is on the published proof page (permalink `ce42dea5`, HTTP 200), which lists the model for each step.
- Councils: plan, patch, shape (ship) and prose rounds are complete. The last round of each is clean. Each critic session is `openai/gpt-6.3-astra` from its transcript.
- Duplicates: none found in submissions.md, the snapshot or the queue dirs.

## Models per step of this lane

| Step | Model |
|---|---|
| Every check, style-check runs, unit reruns, verdict and this summary | Claude Opus 5.5 |

## Follow-ups (not mine to queue)

- `TC_Server.test_001_genkey` (ed448 subtest) failed once in five runs on aws2, both on head and on `main`: an existing flaky test, not caused by this PR.
- After the push, qubes-issues#11366 needs the issue-edit the code lane already noted, because its text describes the old head.
