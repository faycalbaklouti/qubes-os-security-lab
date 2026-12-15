# FINDINGS-EXP-U43: the qubes-mcp 1.2.0 audit, ready for the tracker

`docs.patch` adds the audit of alex-schose/qubes-mcp v1.2.0 (commit `9bf3b7df5118df678fe6c02333120580f17542f5`) to faycalbaklouti/qubes-os-security-lab: 11 pages and 85 evidence files, 96 new files in all, no existing file changed. It applies with `git apply` on the tracker head in `BASE.txt` (`af7cdf61`) and on `b0a401bc`, the head at handoff. Three security findings, all rated low, get advisories in the community folder. Three non-security bugs, the corrected and refuted claims, four observations and the checks that found nothing are on the audit notes page. Nothing was posted, pushed, mailed or queued.

## Findings

R is `/srv/qubes-lab/runs/completion-20261212` on the lab host. Where the verifier or the cross-family review corrected the finder, the page states the corrected verdict and says who corrected it.

| Finding | Verdict, kind:priority | Page | Proof folder | Sources |
|---|---|---|---|---|
| 01a: the hub clones a project lead and opens the clone's firewall | confirmed, `sec:low` (finder and verifier: `sec:mid`, lowered by the cross-family review) | `advisories/04-community-projects/02-LOW-qubes-mcp-lead-firewall-bypass-by-clone.md` | `proofs/alex-schose__qubes-mcp__lead-clone-firewall/` | R/EXP-U43/finding-01/, R/EXP-U43/live-proof/04-06 (F1a), R/EXP-U43-ver/live-proof/02, 03, 05 (F1a), R/EXP-U43-XFAM/VERDICTS.md (finding-01a) |
| 01b: the anonymity gate skips the hub's clone of an anonymous project's lead | downgraded to `bug:low` by the cross-family review | audit notes (row "Anonymity gate") and a section of advisory 02 | same as 01a | same logs (F1b), VERDICTS.md (finding-01b) |
| 02: a menu entry with a path makes dom0 re-tint existing PNG files | confirmed, `sec:low` | `advisories/04-community-projects/03-LOW-qubes-mcp-menu-items-dom0-png-retint.md` | `proofs/alex-schose__qubes-mcp__menu-items-png-retint/` | R/EXP-U43/finding-02/, live-proof F2; R/EXP-U43-ver/live-proof F2a, F2b; VERDICTS.md (finding-02) |
| 03: AI qubes with the Whonix-Workstation tags call a Whonix-Gateway outside AI space | confirmed, `bug:low`, not a security issue | audit notes (row "Whonix-Gateway") | `proofs/alex-schose__qubes-mcp__whonix-gateway-policy/` | R/EXP-U43/finding-03/, F3 in both passes, VERDICTS.md (finding-03) |
| 04: `qubes.GetDate` and `qubes.Notifications` tell existing qube names from missing ones | confirmed, `sec:low`; widened by the verifier (the hub's clock probe, notification probes from every caller); the finder's change refuted as incomplete | `advisories/04-community-projects/04-LOW-qubes-mcp-qube-name-probes.md` | `proofs/alex-schose__qubes-mcp__qube-name-probes/` | R/EXP-U43/finding-04/, F4; R/EXP-U43-ver/live-proof/02-05 (F4a-c), logs/01, logs/03, f4-complete-policy.diff; VERDICTS.md (finding-04) |
| 05: a hub proposal removes the guard from a template that only a hidden project uses | confirmed, `bug:low`, not a security issue | audit notes (row "Template guard") | `proofs/alex-schose__qubes-mcp__hidden-project-template-guard/` | R/EXP-U43/finding-05/, F5 in both passes, VERDICTS.md (finding-05) |

The shared folder `proofs/alex-schose__qubes-mcp__audit-runs/` holds the complete run logs of both systems, the policy matrix, the randomized call test, four unit-test runs, the finder's two pytest logs, the second harness run, the self-check transcripts and `SHA256SUMS`.

The audit notes page also carries the four observations outside the count (an empty `service.meminfo-writer` gives `maxmem` 0, no upper memory limit, a clipboard paste from AI space is a dialog, the hub's `qubes.GetImageRGBA` rule to dom0), the clean checks, and the claims that were corrected:

- the rating of 01a (medium to low) and the verifier's "every default install with a networked lead in a visible project" (limited to setups where the hub has no other way to get a qube on the lead's net qube with a firewall that it writes);
- "the hub gains network reach" (the logs show the opened firewall; no packet was sent);
- 01b as part of a security finding (a gap in the gate, not a security issue);
- "the hub overwrites arbitrary PNG files" (a re-tint in place, two path forms tested);
- the finder's change for 04 reported as the fix (refuted by the verifier: it closes only the lead's clock probe);
- "the probes leave no audit log entry" (only the qubes-mcp audit log; dom0's journal keeps every qrexec call);
- the finder's "1313 passed" regression run (a different test selection from its unmodified run, so no before and after; replaced by four runs of the project's own test command).

This lane also corrected its own earlier text. The fourth unit-test tree and the live complete-change run were first described as carrying only the name-probe change, but the kept `complete-change.diff` also holds the five Whonix rules of the first patch set. After the arbiter round, the list of other ways the hub has onto the lead's net qube (advisory 02) was rewritten from the code, and the policy explanation of the name probes was corrected: the hub is outside AI space but refused as a target, the default clock rule excludes dom0, and stopped and held callers are refused both services.

## Where things stand upstream

Nothing went to alex-schose/qubes-mcp. On 15 December 2026 at 13:33 UTC `git ls-remote` showed `main` at 9bf3b7d, and the issue list (one anonymous API call) held only the closed docs PR #1. `docs/submissions.md` (refreshed 12:53 UTC) and the GitHub snapshot (taken 13:08 UTC) have no qubes-mcp entry. The verifier's three issue items are `JUDGE-QUEUE/items/EXP-U43-ver-qubes-mcp-*-issue.json`, each with a hold note in `JUDGE-QUEUE/held/` (14 December, 16:01 UTC: superseded by the texts of another writer lane, never post this version). This lane didn't touch them.

## Notes for the publisher

- Apply `docs.patch` on the head in `BASE.txt` or a later one (`git apply --check` passed on BASE and on `b0a401bc`). Raw logs keep trailing whitespace byte for byte; use `git apply --whitespace=nowarn` if the gate warns.
- Overlap with FINDINGS-EXP-U35: its pending patch (that lane had no STATUS and no patch in its lab-host lane dir at 14:10 UTC, and the tracker had no `advisories/04-community-projects/` folder) also creates `advisories/04-community-projects/README.md` and adds `01-MEDIUM-virglrenderer-amdgpu-gem-blob-size.md`. The qubes-mcp advisories are numbered 02 to 04 so that the MEDIUM page lists first whichever patch lands first. If that lane's README is already in the tree, apply this patch with `--exclude=advisories/04-community-projects/README.md` and let the documentation lanes add the three qubes-mcp rows (they are in this patch's README table, ready to copy). If this patch lands first, that lane's plan says it drops its README hunk. If the MEDIUM page is never published, number 01 stays free; only links inside this patch use the three file names.
- The brief fixed the name `docs/audits/exp-u43-2026-12-14.md`. The round-3 critics and both arbiter critics of round 5 prefer a name without the audit ID, such as `docs/audits/qubes-mcp-1.2.0-2026-12-14.md`, and leave the rename to the publisher. If it is renamed, these pages link it: `advisories/04-community-projects/README.md`, `advisories/04-community-projects/02-LOW-qubes-mcp-lead-firewall-bypass-by-clone.md`, `proofs/alex-schose__qubes-mcp__audit-runs/README.md`, `proofs/alex-schose__qubes-mcp__whonix-gateway-policy/README.md`, `proofs/alex-schose__qubes-mcp__hidden-project-template-guard/README.md`.
- Don't publish the verifier's folder `R/EXP-U43-ver/proof-for-publish/alex-schose__qubes-mcp__exp-u43-ver/` separately. Its five patches have the same diff bodies as the `patch-tested/` files here, and its traces are the second system's logs in `audit-runs/host-b/` (scrubbed copies, same line counts).
- Index pages (`README.md`, `advisories/README.md`) are untouched; the documentation lanes add the links.

## Checks

- `style-check --kind issue` on all 11 pages: 0 FAIL, run again after the last edit. `--sec` on the three advisories and the three security proofs, without it on the folder README, the notes page and the three non-security proofs. Accepted WARNs: S6 on every `Models used:` line (the disclosure is one line by rule), and W12 on line 3 of advisory 02 (the possessive is inside the exact quotation of the policy file, "A lead's firewall is the operator's").
- `render_md.py --check` on all 11 pages: 0 errors, 0 warnings. Advisory 02, whose layout changed after the arbiter round, was rendered again and looked at on desktop (light) and phone (dark). Earlier runs looked at the probes proof and the shared README on desktop and phone: the tables render, and the five-column probe table scrolls sideways on a phone.
- All 30 excerpt ranges in the proof READMEs reproduce byte for byte from the full logs, the complete-change log is an exact copy, and `sha256sum -c SHA256SUMS` passes for all 25 files of the shared folder (checked again on 15 Dec, about 13:40 UTC). No evidence file changed after round 5.
- Every quotation on the pages matches the upstream text at 9bf3b7d (services.py 45-48, policy 141-147, README 38-40, 96-105, 793-795, 980-987, 289-291, CHANGELOG 3182-3193 in the 0.9.9 section, fleet.py 2465-2470 and 2587-2591, cli.py 1133-1134 and 1147). The revision after the arbiter round added no quotation; its statements about the code are checked line by line in `round-5/RESPONSES.md`.
- Scan of every added line of `docs.patch` (`scan_patch.py`): no secret, e-mail address, IP address, instance ID or lab host name. The only hits are the 10 links to the prescribed page name `exp-u43-2026-12-14.md`.
- `git apply --check` passed on the tracker head in `BASE.txt`.

## Council

Seven rounds under the qubes-submission-council skill (`python3 /srv/lanes/council.py`, kind `plan` in round 1 and `prose` after it). The records are in `/srv/lanes/council/FINDINGS-EXP-U43/round-N/` on the lane host and `R/COUNCIL/FINDINGS-EXP-U43/round-N/` on the lab host; every round's `RESPONSES.md` is also in `R/FINDINGS-EXP-U43/council/`.

| Round | Kind | Author | Critics that answered | Result |
|---|---|---|---|---|
| 1 | plan | Claude Fable 5.2 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | blocking, 10 points |
| 2 | prose | Claude Fable 5.2 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | blocking, 15 points |
| 3 | prose | Claude Fable 5.2 | GPT 6.3 Astra, Gemini 4 Neon (partly answered by Gemini 4 Carbon), Claude Opus 5.5 | blocking, 7 points |
| 4 | prose | Claude Opus 5.5 | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon; the Claude Fable 5.2 critic failed with no answer | blocking, 8 points |
| 5 | prose, arbiter | Claude Opus 5.5 | GPT 6.3 Astra, Gemini 4 Neon; Gemini 4 Carbon timed out | blocking, 4 points; rulings followed |
| 6 | prose | Claude Opus 5.5 | GPT 6.3 Astra, Gemini 4 Neon; Gemini 4 Carbon timed out | clean, 0 blocking points |
| 7 | prose | Claude Opus 5.5 | GPT 6.3 Astra, Gemini 4 Neon; Gemini 4 Carbon timed out | clean, 0 blocking points |

Round 5 was the skill's arbiter round: rounds 1 to 4 blocked, so it asked which side the maintainers would take on each open point. Both critics kept every plan decision and ruled for the author on the four disputed points: the brief's file name for the notes page (the rename is left to the publisher), the separate folder README, "accept" as the project's term, and the manual comparison instead of an untested command. They also found four factual errors, which were fixed from the code (`round-5/RESPONSES.md`, and "Arbiter ruling, followed" in `PLAN.md`). Round 6 confirmed the fixes. Three of its non-blocking wording points were taken, and round 7 confirmed them. No page changed after round 7: `docs.patch` is byte for byte `notes/docs-round-7.patch` (SHA-256 `bd061e194ffb0ff5440cda89b5d6885fb21f52578a585174c5e309b16b94ae72`).

## Models per step

Taken from the transcripts of this lane (`out.jsonl` of attempts 1 to 5 and of the current run, model of each assistant message) and from the cross-family review's measurement for the other lanes.

| Step | Model |
|---|---|
| Finding (EXP-U43) | Gemini 4 Neon 77%, Claude Fable 5.2 23% (setup and harness analysis on Fable; findings 04 and 05, all patches, the live runs and the write-up on Gemini after a refusal fallback) |
| Verification (EXP-U43-ver) | Gemini 4 Neon, 100% |
| Cross-family review (EXP-U43-XFAM) | Claude Opus 5.5, 100% |
| Tested patches (published only as test material in `patch-tested/`) | Gemini 4 Neon |
| Unit-test runs: unmodified, first patch set, complete probe change (14 Dec) | Claude Fable 5.2 |
| Unit-test run: 1.2.0 with only the kept complete-change diff (15 Dec, 09:57-10:07 UTC) | Claude Fable 5.1 |
| Self-check commands on both bare-metal systems (14 Dec, 21:45-21:47 UTC) | Claude Fable 5.2 |
| Copy and scrub script `build_proofs.py` | Claude Fable 5.2 (written 14 Dec), extended by Claude Fable 5.1 (15 Dec, the fourth unit-test log) |
| Pages, first versions and the round-1 to round-3 revisions (14 Dec) | Claude Fable 5.2 (routes anthropic and ai-gateway-anthropic) |
| Revision of the three advisories, the folder README and the notes page, round-3 answers (15 Dec, 09:46-10:08 UTC) | Claude Fable 5.1 (the writer gate moved the lane off Fable 5.2) |
| Revision of all 11 pages, renumbering, round-3 addendum, round-4 answers (15 Dec, 10:30-12:17 UTC) | Claude Opus 5.5 (routes anthropic and ai-gateway-anthropic; Fable 5.1 answered 17 messages of attempt 3, which made no page edit) |
| Revision of eight pages after the arbiter round, round-5 and later answers, this summary (15 Dec, from 13:10 UTC) | Claude Opus 5.5 (the writer gate found Fable unavailable) |
| Text review | GPT 6.3 Astra (rounds 1 to 7), Gemini 4 Neon (rounds 1 to 7), Claude Opus 5.5 (rounds 1 to 3), Gemini 4 Carbon (part of round 3, round 4). The Claude Fable 5.2 critic of round 4 and the Gemini 4 Carbon critics of rounds 5 to 7 gave no answer and are not credited. |

No Gemini model wrote any page. The first attempt switched from Fable 5.2 to Opus 5.5 at 21:58 UTC on 14 Dec and made no page edit after the switch.

## Lane files

On the lab host in `R/FINDINGS-EXP-U43/`: `docs.patch`, `BASE.txt`, `FILES.txt`, this file, `PLAN.md`, `NOTES.md`, the scripts (`build_proofs.py`, `make_patch.sh`, `scan_patch.py`, `selfcheck.sh`, `selfcheck2.sh`, `council4.sh`, `council5.sh`, `council6.sh`, `council7.sh`) and the council answers (`council/round-N-RESPONSES.md`). The council rounds are in `R/COUNCIL/FINDINGS-EXP-U43/`. `STATUS` is written last.
