# RESUBMIT-V3-app-linux-split-gpg2: summary

Lane dir on the lab host: `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-app-linux-split-gpg2/`. Writer: Claude Opus 5.5 (the writer gate's choice while Claude Fable 5.2 access is constrained).

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-app-linux-split-gpg2#43](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/43) `[sec:mid]` | rewrite: every changed line written again in this lane on 16 Dec 02:33 UTC (the 15 Dec author's transcript is unrecoverable), same behaviour, files and trees as the tested fix of 15 Dec (`13b6c335`), in three commits; see `PR-43/DECISION.md` | `af0e9d26` test that passes on `main`; `2c78db34` fix; `506a97aa` test that needs the fix. Final tree `cebb9a7ef9a86da0a785fa02c7d4e98b763c670d` | before (PR head `e1983c03`): 2 files changed, 403 insertions(+), 14 deletions(-); after: 3 files changed, 93 insertions(+), 1 deletion(-) | CI commands pass on every commit (GnuPG 2.4.4: build, 28/28/29 tests OK, pylint 10.00, mypy clean); suite passes on every commit in Debian 12 (GnuPG 2.2.40) and Debian 13 (GnuPG 2.4.7); `test_015` fails on `main`, passes, fails reverted; mutation arms fail as they should | end to end on Qubes OS 4.3.2 bare metal (15 Dec, same tree), publish `proof-for-publish/QubesOS__qubes-app-linux-split-gpg2__43-revision/` | `JUDGE-QUEUE/items/RESUBMIT-V3-app-linux-split-gpg2-PR-43.json` (`pr-revision`, no `reply_file`: nobody asked) |

## Proof folder to publish

- `proof-for-publish/QubesOS__qubes-app-linux-split-gpg2__43-revision/` as `proofs/QubesOS__qubes-app-linux-split-gpg2__43-revision/`; the body's `PROOF_URL` is its README permalink. README written by Claude Opus 5.5. It holds the three patches, the 15 Dec build and end-to-end logs with all their scripts (the 15 Dec folder lacked four of the scripts its README linked; copied from the bare-metal host), and this lane's unit, arm, mutation, scratch and Debian logs. Local paths are shortened to `/work`, and one internal label in two scripts is replaced (said in the README).
- The folder of the same name in lane RESUBMIT-CODE-app-linux-split-gpg2 is superseded by this one: don't publish it.

## Models, per step (from the records named)

| Step | Model | Record |
|---|---|---|
| Finding (1 Dec) | Gemini 4 Carbon | `RESUBMIT-ATTRIB/attribution.json`, entry for this PR |
| First PR text (10 Dec) | Gemini 4 Carbon; later body edits Claude Opus 5.5 | same |
| First patch (10 Dec), live verification of it (12 Dec) | Claude Opus 5.5 | same |
| This fix, code and tests, as shipped (written again 16 Dec 02:33 UTC, from `main`) | Claude Opus 5.5 | this lane's session transcript (`PI_MODEL=claude-opus-5-5`, no fallback turn); the first writing of the same files (15 Dec, lane RESUBMIT-CODE-app-linux-split-gpg2) has no recoverable transcript |
| Shape review of the code as written again (16 Dec) | Gemini 4 Neon (GPT 6.3 Astra failed after 10 s: not done) | `COUNCIL/RESUBMIT-V3-app-linux-split-gpg2-PR-43-rewrite/round-1/SUMMARY.md` |
| End-to-end runs on Qubes OS 4.3.2 (15 Dec) | Claude Opus 5.5 | same |
| Review of the fix (15 Dec) | GPT 6.3 Astra, Gemini 4 Neon (Gemini 4 Carbon timed out: not done) | `COUNCIL/RESUBMIT-CODE-app-linux-split-gpg2-43/round-2/SUMMARY.md` |
| Decision, plan, commit split, commit messages, unit, CI and Debian runs, FACTS.md, proof README, the disclosure sentence (16 Dec) | Claude Opus 5.5 | this lane's transcript: every assistant message `anthropic/claude-opus-5-5`, no fallback |
| Review of the plan, the patch and the final tree (16 Dec) | GPT 6.3 Astra (one critic per round; actual model `gpt-6.3-astra`) | `COUNCIL/RESUBMIT-V3-app-linux-split-gpg2-PR-43/round-1..3/SUMMARY.md` |
| PR description (16 Dec) | Claude Opus 5.5 (`prose_writer.py`, `MODEL.txt`: `claude-opus-5-5`); cuts and reader check by GPT 6.3 Astra | `/srv/prose-writer/RESUBMIT-V3-app-linux-split-gpg2-PR-43/MODEL.txt`, `COUNCIL/RESUBMIT-V3-app-linux-split-gpg2-PR-43-body/round-1/SUMMARY.md` |

No Gemini model wrote anything that ships from this lane. The body's last line is the one-sentence disclosure; the proof README has the per-step `Models used:` line.

## Council record

- `COUNCIL/RESUBMIT-V3-app-linux-split-gpg2-PR-43/round-1` (plan): blocking, 4 points, all answered in `RESPONSES.md`; decision appended to `PR-43/PLAN.md`.
- `round-2` (patch, series `54964ff9`, same trees): `RESULT: clean`; two commit-message points taken (no file change), two rejected to keep the tested tree.
- `round-3` (shape, removal-only, tree `cebb9a7e` in `TREE.txt`): `RESULT: clean`, `VERDICT: ship`.
- `COUNCIL/RESUBMIT-V3-app-linux-split-gpg2-PR-43-rewrite/round-1` (shape of the code as written again, head `506a97aa`, tree `cebb9a7e` in `TREE.txt`): `RESULT: clean`, `VERDICT: ship`, no points (`RESPONSES.md`). A new item because `council.py` refused round 4 of the first.
- `COUNCIL/RESUBMIT-V3-app-linux-split-gpg2-PR-43-body/round-1` (prose, cut-only plus reader): `RESULT: clean`; two security-grounds facts restored, two skimmed sentences deleted (`RESPONSES.md`).

## Checker warnings and their answers

`PR-43/style-check.txt` (body, three commit messages, shape) and `PR-43/style-check-proof-readme.txt`: no FAIL anywhere.

- Body, `lead` (the first sentence names `qubes.Gpg2`): kept. A `sec` lead names the attacker by role and what it controls (D4.1); the qrexec service is what the policy grants that qube, it is the sentence's only identifier, and the cut round kept it.
- Body, `W11` ("PKSIGN requires `s`, `c` or `a`."): kept. The letters are GnuPG's own capability flags, which a maintainer compares with `gpg --with-colons`; the fix commit's message spells out their meaning, and the cut round produced this shorter form.
- Proof README, `models-line`: this is the proof page, where the per-step list belongs.
- Proof README, `S11` and `S6` on the `Models used:` line: the checker accepts model names only on that one line, so the list stays one line; the dates in parentheses tell which session did each step.
- Commit messages and shape check: no warnings.

## Final check (qubes-code-quality C8; the signature row is the judge's)

| # | Result |
|---|---|
| 1 | guide read at 00:4x UTC (`NOTES.md`), before the first commit (01:0x UTC) |
| 2 | demonstrated security issue (`sec:mid`, end to end); no review to answer; QubesOS disclosure rule followed; not retired or issue-first; our own PR, no other open PR or queue item for it |
| 3 | reproduced on `main` `c72f19ce`: `test_015` fails there; the 15 Dec stock arm ran 1.1.16, whose server module is `main`'s |
| 4, 5 | owner note and duplication counts in `PR-43/DECISION.md` |
| 6 | triage and shortstat in `NOTES.md` and each round's `RESPONSES.md`; nothing grew |
| 7 | 26 changed non-test lines (12 code lines); every hunk has its reason in the commit message |
| 8 | lint and tests pass on every commit, compared with `main`; no packaging change needed (no new file) |
| 9 | three arms recorded; 52 test code lines, under the 60-line mark |
| 10 | built as shipped (RPM from the same tree) and run on Qubes OS 4.3.2 before, after and reverted, with the must-keep-working list (normal and hidden-recipient decryption, signing denied and approved) |
| 11 | `commit-msg` 0/0 on all three; no fixup or merge commits; no trailers |
| 12 | shape review by another family: ship for `cebb9a7e`; shape check 0 FAIL, 0 WARN |
| 14 | nobody asked for a change; the diff shrank from 403+/14- to 93+/1- |
| 15 | n/a |
| 16 | body passed D6 and `style-check` (0 FAIL; WARNs answered above) |

## Follow-ups, not queued by this lane

- The text of QubesOS/qubes-issues#11366 describes the PR's old head ("`SETKEY` on the `[S]` subkey returns ... Wrong key usage"). After this push it needs an issue-edit: with this branch SETKEY answers OK and the PKDECRYPT or PKSIGN after it is refused. Draft note from the 15 Dec lane: `RESUBMIT-CODE-app-linux-split-gpg2/tracker-notes/qubes-issues-11366-text-after-revision.md`.
- Tracker notes from the 15 Dec lane (non-security, not this PR): hidden-recipient decryption with GnuPG 2.2 clients already fails on `main` (`SCD GETINFO version` is filtered); `TC_Termination.test_003_agent_kill` waits a fixed 2 seconds.
- Revision `13b6c335` of lane RESUBMIT-CODE-app-linux-split-gpg2 was never queued and is superseded by this item.

## Resources

No VM, qube or lab was started by this lane (also none in the 02:33 UTC session: the tree is unchanged, so the 15 Dec end-to-end proof holds); perf3bm was only read (scripts copied), its lock untouched. The Debian containers ran with `podman --rm`. GitHub data came from the snapshot of 15 Dec 23:51 UTC and anonymous `git ls-remote`/`git clone`; no API call was needed.
