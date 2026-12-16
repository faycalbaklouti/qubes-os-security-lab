# EXP-U57-11369-FABLE-A2: correction of our comment 7690500383 on QubesOS/qubes-issues#11369, and the reply to @ryrona2

Tag and grounds first, for the judge: the re-check doesn't change the issue's security grounds, so I propose no tag change (`[feat:mid]`; the maintainers' labels are C: Xen, security, P: default). The four grounds of the lazy-FPU item stand. The attacker is code in a qube on the same physical core as another qube. It sees activity across the isolation between qubes (whether the other qube used AVX registers, not their contents). The precondition is lazy FPU switching, which Xen 4.19.6 in R4.3.2 uses by default on AMD, on Intel outside family 6 and on some Atom and Knights models (source reading, not measured on AMD). It was shown on a bare-metal Xeon with eager switching forced off. Two things narrow the issue. R4.4 isn't affected, because Xen 4.22 has no lazy mode. And the HWP `performance` preset doesn't stop the clock channel, so for that item no cheap setting was found; only a fixed `desired:35` stopped it, and its power cost wasn't measured. A judge may re-judge the tag with these facts.

## What goes where

| Order | Queue item | Kind and target | Planned file (sha256) |
|---|---|---|---|
| 1 | `EXP-U57-11369-FABLE-A2` | `comment-edit` of comment 7690500383 on QubesOS/qubes-issues#11369, in place | `texts/comment.md` (`f5124fb0b15ae63f08bb9f58aa7ca74204b8a2a26a0b24bb5a97289100536379`) |
| 2 | `EXP-U57-11369-FABLE-A2-reply` | `comment` on QubesOS/qubes-issues#11369 answering @ryrona2's 7728989667, posted only after item 1 is done | `texts/reply.md` (`38d7b99ad37025f0593855bf0c6bb25bf62ac0e7fe3c86c01d97220237fd0fd0`) |

No titles: both are comments. Before the edit, the judge publishes the proof folder below; `PROOF_URL` in the comment becomes the commit permalink of its README.md, the only byte change allowed. The judge then applies `tracker-fix/tracker-fix.diff` to the first record's page and its index row. The edit's expected live body is sha256 `02f83b182282730d90b919ff4de561bb0d7f94bfa242f221035f66b3db5bb827` (15,005 bytes, never edited), read from the live API at 21:33:31Z. Both manifests carry their posting conditions: hash checks, a re-read of the thread, the disclosure check and the order.

Proof folder to publish: `/srv/qubes-lab/runs/completion-20261212/EXP-U57-11369-FABLE-A2/proof-for-publish/QubesOS__qubes-issues__11369-recheck/` (537 logs, the probe sources, README.md with sha256 `3b46df79...`, tables.md, results.json). It is identical to the folder EXP-U57-11369-FABLE prepared (`diff -rq` clean).

## What the texts say

The comment replaces our 1,100-word comment with a current-state text (673 visible words, most of them inside three folds). It leads with the result that changed: neither `cpufreq=hwp:hdc=no` nor the `performance` preset stops two cooperating qubes on separate cores from passing data through clock changes. Then come one table of bits right for both receiver types, the setup, the lazy-FPU result with its limits, the R4.3 and R4.4 split from the Xen source, and the lock-hardening cost, which these runs can't separate from differences between boots. The folds hold verbatim command output from the proof folder.

The reply (458 visible words) follows the account owner's framing (`texts/user-steer.md`). It first declines the test offer (nothing to run yet), apologizes for the wall of text and names the two main corrections, since an in-place edit sends no notification. It explains the basis of the issue: walling off CPU features that are risky for side channels, the same reasoning as `smt=off` by default, while microcode is the better fix for CPU bugs and the Data leaks page says Qubes OS can't prevent all leaks. It gives the lazy-FPU example with the re-check's counts: 64 of 64 bits at 20 bit/s in four runs, and 60 and 62 of 64 at 200 bit/s with a busy sender (the owner's "95%" was the first measurement's 61 of 64). Eager switching cost nothing measurable. It ends with E-core clusters sharing an L2 cache, which `smt=off` doesn't separate, and the chips that have E-cores but no Hyper-Threading at all.

## What this lane changed

The lane moved from lanes4 at 21:23Z. Round 12 of EXP-U57-11369-FABLE had judged the texts clean, but its points were never answered. I answered them in `COUNCIL/EXP-U57-11369-FABLE/round-12/RESPONSES.md` and changed three things:
1. Reply: "I measured two such leaks." became "My comment above describes two such leaks." The sentence is the antecedent of "In one" and "In the other", and it gives the summary of the long comment that the owner asked for (GPT 6.3 Astra's point, partly accepted).
2. Reply: the E-core chip sentence now has a three-word subject: "Some newer chips have E-cores but no Hyper-Threading at all: Lunar Lake and Arrow Lake outside its U series. On those, `smt=off` has nothing to turn off." (Gemini 4 Neon, S2).
3. Both disclosure lines name Claude Opus 5.5 among the reviewers, because it was a valid plan critic in round 1.

The tracker fix had to be regenerated. Commit 7f9fa27d (17:11Z, "docs: rewrite proofs-07 for clarity") rewrote the first record's page, so the old diff no longer applied, and the rewrite still said three things the re-check refutes. It said the `performance` preset showed no channel, that lock hardening cost +0.9 to +1.4%, and that the shared L3 was a probable lower bound for E-cores. The new diff adds a short note at the top with the four corrections and a link to the re-check. It also scopes or corrects the same statements in place, extends the page's Models line and replaces the index row. The old diff is kept as `tracker-fix.diff.r12`.

## Council record

| Round | Item | Kind | Result |
|---|---|---|---|
| 1 | EXP-U57-11369-FABLE | plan | blocking (13 points); GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 |
| 2 to 4 | EXP-U57-11369-FABLE | texts | blocking, every point answered |
| 5 | EXP-U57-11369-FABLE | plan after the owner's steer | blocking; Gemini 4 Carbon timed out |
| 6, 7 | EXP-U57-11369-FABLE | texts | incomplete (1 and 0 valid critiques), counted as not done |
| 8 to 12 | EXP-U57-11369-FABLE | texts | clean, blocking 1, clean, blocking 1 (Arrow Lake U series), clean |
| 13 | EXP-U57-11369-FABLE-A2 | texts, final | clean: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon all "ready", 0 blocking; no text change after it |

Folders: `/srv/qubes-lab/runs/completion-20261212/COUNCIL/EXP-U57-11369-FABLE/round-1..12` and `COUNCIL/EXP-U57-11369-FABLE-A2/round-13` (aws2: `/srv/lanes/council/EXP-U57-11369-FABLE-A2/round-13`), each with SUMMARY.md and RESPONSES.md. Round 13's inputs are byte-identical to the planned files. PLAN.md records the options, the maintainers' preference with evidence, and the choice (in-place edit plus one reply, built on the owner's framing, no PR).

## Checks

| Check | Result |
|---|---|
| style-check `--kind comment` and `--kind reply`, `--repo QubesOS/qubes-issues` | comment.md 0 failures, 1 warning; reply.md 0 failures, 1 warning, 1 INFO |
| Folds of comment.md against a re-run of their commands in the proof folder (21:41Z) | all three byte-identical |
| Proof folder: lab, lane and host names, IPv4 addresses | none found |
| Proof folder: `py_compile` and `bash -n` on src/ | clean |
| Proof README: style-check `--kind issue`; `render_md.py --check` in the published layout | 0 failures, 0 warnings; 0 errors, 0 warnings |
| Tracker fix: `git apply --check` on tracker 13df56b3 | passes |
| Patched first-record page: style-check `--kind issue`; render check; screenshots | 0 failures, 0 warnings; 0 errors, 0 warnings; the note looked at in desktop light and phone dark |
| Patched proofs index: style-check `--kind issue` | 53 failures and 1 warning before and after; none in the changed row |

Answers to the warnings. Both S6 warnings sit on the closing disclosure line, which must stay one `Written with AI assistance (<steps and models>).` sentence naming every step and model. The reply's INFO W3 note on "have a test" is a false hit: "a test" is a test to run, which the reader offered. The proofs index's 53 failures are pre-existing in other rows (version strings read as IP addresses, "Three-arm", no Models line on an index page). My one changed row adds none, and fixing other rows is outside this item.

## Duplicate check and thread

Live thread, anonymous API at 21:33:31Z: only our 7690500383 (unchanged) and @ryrona2's 7728989667 (quotes nothing). The snapshot taken 21:43:29Z shows no later activity. The judge queue (items, claimed, done, held) has nothing new for #11369 since 13:00Z and nothing that answers @ryrona2, and the old lane queued nothing. `docs/submissions.md` (tracker 45fe6205) lists only the issue. `ACTIONS.md` lists only the comment of 14 Dec. Not a duplicate.

Superseded by these two items, both already held: `EXP-U57-comment-7690500383-edit` (held 15 Dec for the writer lane) and `TIGHTEN-POSTS-20261214-r01-QubesOS-qubes-issues-11369-c7690500383`. The second item's `items/` JSON points at a text that still says the `performance` preset closes the channel, so it must never be released. Item 1's condition 6 closes both after the edit.

## Model record

| Step | Model | Evidence |
|---|---|---|
| First measurements (EXP-11369-SIDECHAN, 14 Dec) | Gemini 4 Neon | EXP-U57 SUMMARY.md model record |
| Number check and posting of the original comment (JQ-11369) | Gemini 4 Neon, after Claude Opus 5.5 declined the intake | EXP-U57 SUMMARY.md model record |
| Re-check on bare metal, KSM off; source reading; probes; proof README (EXP-U57) | Claude Opus 5.5 | EXP-U57 transcript: 1,945 assistant messages, all claude-opus-5-5 |
| First PLAN.md and the Xen source check (EXP-U57-11369-FABLE, attempt 3) | Claude Fable 5.2 | old lane NOTES.md: 48 Fable 5.2 answers |
| Texts, CLAIMS.md, folds tool, proof README revision, round responses (EXP-U57-11369-FABLE, attempts 4 to 6 and later) | Claude Opus 5.5 | old lane NOTES.md: 159 and 107 Opus 5.5 answers, plus 4 GPT 6.3 Astra error stubs that answered nothing; for rounds 9 to 12, the council summaries' author field. The transcript after 16:14Z is on lanes4, unreachable since about 19:59Z, and no copy exists on aws or aws2 |
| This lane: round 12 and 13 responses, the reply and disclosure edits, the regenerated tracker fix, the checks, notes, manifests and this summary | Claude Opus 5.5 | `/srv/lanes/EXP-U57-11369-FABLE-A2/out.jsonl`: 64 assistant messages at 21:52Z, all claude-opus-5-5, no refusal fallback. The writer gate chose Opus 5.5 because Fable 5.2 is constrained (err.log 21:25:50Z) |
| Council critics | round 1: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5; rounds 2 to 13: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (the Fable 5.2 slot gave no valid critique in rounds 2 and 3) | council SUMMARY.md files |

No Gemini model wrote any submitted text or user-facing page; Gemini 4 Neon and Gemini 4 Carbon only critiqued. Both disclosure lines name exactly these models.

## Follow-ups, not queued

- The issue body still lists `main 9b0525d` for the lazy-FPU item and says only `CR4.PKE=0` guests leak (EXP-U57's finding). Its rework belongs to RESUBMIT-ISSUES-qi-3, with the facts in `EXP-U57/issue-body-handoff.md`; that lane has no STATUS and queued no issue edit.
- The DOCS-REFRESH lane should keep the corrections when it next rewrites the first record's page.
- Hardware we don't have: a bare-metal AMD Zen (lazy FPU is the default there on R4.3.2) and an Intel hybrid CPU (E-core L2 clusters).

## Hosts and cleanup

No VM, lab boot, package swap, lock or monitor was used by this lane, and none was left by the old one. Work ran on aws2 (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636) and the lab host (read-only tracker checks, the lane dir, the queue, the council copies). The scratch render tree and screenshots on aws2 were removed after the checks.

## Files (lab host, `/srv/qubes-lab/runs/completion-20261212/EXP-U57-11369-FABLE-A2/`)

PLAN.md, NOTES.md, SUMMARY.md, STATUS; `texts/` (comment.md, reply.md, CLAIMS.md, sources.md, user-steer.md, ryrona2-comment.md, issue-body-11369.md); `proof-for-publish/QubesOS__qubes-issues__11369-recheck/`; `tracker-fix/` (tracker-fix.diff, base-head.txt, base/, files/, tracker-fix.diff.r12); `queue/` (copies of both manifests); `tools/folds.py`, `work-folds/`, recount.sh, make_proof.sh.


## Hold fix, 16 Dec (2026-12-16T12:15:20Z): reply.md written again in a readable session

The pre-judges held EXP-U57-11369-FABLE-A2-reply because most of the earlier reply.md came from the unreadable lanes4 transcript. This session (aws2, every assistant message anthropic/claude-opus-5-5; the writer gate found Fable unavailable) wrote reply.md again from CLAIMS.md, user-steer.md and @ryrona2's comment. No fact changed, so the proof folder, CLAIMS.md and the posted comment edit stay as they are. Kind and priority are unchanged ([feat:mid]); the reply makes no new security claim.

| Step | Model |
|---|---|
| First measurements (EXP-11369-SIDECHAN) | Gemini 4 Neon |
| Bare-metal re-check, source reading (EXP-U57) | Claude Opus 5.5 |
| First plan, Xen source check | Claude Fable 5.2 |
| Plan revisions | Claude Opus 5.5 |
| This reply text (16 Dec) | Claude Opus 5.5 |
| Cut and reader review of this text, rounds 1 and 2 | GPT 6.3 Astra |

Council: COUNCIL/EXP-U57-11369-FABLE-A2-reply/round-1 (clean; 12 cuts taken, 2 repaired) and round-2 on the final bytes (clean; 9 rewordings rejected with reasons). The final reply.md has sha256 d279c940..., byte-identical to round-2/inputs/reply.md. The old text is kept as texts/reply.lanes4-38d7b99a.md, for the record only.

Style check (--kind reply and --kind comment, QubesOS/qubes-issues): 0 failures. WARN S6 on the disclosure line: it stays one sentence, as the disclosure form requires. INFO W3 on "have no test": the noun is the test he offered to run, so no verb fits better.

Thread check at 2026-12-16T12:15:20Z: two comments only (ours 7690500383, edited 15 Dec 22:34:54Z; @ryrona2 7728989667). Queue item updated in place: JUDGE-QUEUE/items/EXP-U57-11369-FABLE-A2-reply.json (planned_sha256 d279c940...). Reasons: DECISION.md.
