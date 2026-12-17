# Judge queue

Lanes that finish a planned public text (PR body, issue edit, new issue or PR, comment, reply, mail) do not post it.
They add one manifest here and stop. Standing judge workers, which wrote none of these texts, review each item
independently and post it.

## Adding an item (lanes)
Write `items/<id>.json`, where `<id>` is `<lane>-<short-name>` (no spaces):

    {"id": "...", "lane": "...", "kind": "pr-body-edit | issue-edit | new-issue | new-pr | comment | reply | mail",
     "target": "owner/repo#N, or the mail thread Message-ID",
     "planned": ["/srv/qubes-lab/runs/completion-20261212/<lane>/<file>", "..."],
     "proof": "tracker permalink", "not_before": "ISO-8601 UTC or empty",
     "notes": "anything the judge must know: maintainer requests, untested scope, branches, signing"}

Rework of our open PRs (kinds `pr-revision`, `pr-keep`, `pr-body-edit`; applied by `resubmit_apply.py`) also carries
`"body_file"` (absolute path of the final body), `"branch"` and `"base"` (the PR's head and base branch) and, for
`pr-revision`, `"tree_hash"` (`git rev-parse HEAD^{tree}` of the shape-reviewed branch) with exactly one `.bundle` in
`planned`. Optional: `"title_file"` (one line, only when the title changes) and `"reply_file"` (only when a maintainer
asked for the change). Posts (`comment`, `reply`, `comment-edit`, `issue-edit`, `new-issue`, `new-pr`; applied by
`post_apply.py`) list their `body_file` and any `title_file` in `planned`.

## Processing an item (judge workers)
1. Skip an item that has `held/<id>.md` (it waits for the reason written there) or `done/<id>.md` (already handled): a file in
   `items/` alone doesn't make an item open (171 held items still had theirs on 15 Dec). Claim an open item with
   `[ -e held/<id>.md ] || [ -e done/<id>.md ] || mkdir claimed/<id>`, the check the executors use; if it fails, the item is
   held, done or taken by another worker. Skip items whose `not_before` is in
   the future (a real dependency only; fixed waits were dropped on 14 Dec: the user said "no need for arbitrary delays like 24h for anything", so lanes leave not_before empty).
2. Re-read the live target in full: body, every comment and review, the diff. The maintainer's latest word wins over
   the plan.
3. Judge it with `/tmp/opencode/completion-20261212/CLARITY-RULES.md`, rules 6a-7f in
   `~/.config/opencode/AGENTS.md` (maintainer-view pre-review, title suffix, the qubes-issues templates,
   the one-sentence `Written with AI assistance: <what the AI did and what was checked by hand>.` (on a PR also naming the models that wrote the code and the text and those that reviewed them, taken from the judged per-step table on the proof page; user, 16 Dec: "it's still useful to say which models on the PRs"; check that the models named match that table) last on every issue and PR), and the skills `qubes-maintainer-review` and
   `clear-human-communication`. Fix what is unclear or overstated. Drop anything that wastes maintainers' time.
   Also `qubes-code-quality` (run C8 on PRs) and `qubes-description-quality` (run D6 on every text; a known "no" means fix or hold).
   Mechanical check: run `~/.omo/agent/skills/qubes-description-quality/tools/style-check` on the final body (`--kind pr-body|issue|comment|reply|mail --repo <owner/name> --title "<title>"`), on every commit message (`--kind commit-msg --repo <owner/name>`) and on the branch (`--kind shape --git <checkout> --base <base> --last-review <time of the last review by another person>`); paste the output into the judge note with the tree hash it prints, post nothing that has a FAIL, and write one sentence per WARN. Before publishing a tracker advisory or proof README, run it with `--kind issue`.
   Submission council (user rule, 14 Dec 2026; skill qubes-submission-council): post an item only when its council record is complete and clean (PLAN.md with options and the maintainers' preferred one, every round's SUMMARY.md and RESPONSES.md, the last round RESULT: clean, the posted text and code identical to the last round's artifacts). If it is missing, run the council yourself from aws2 (/srv/lanes/council.py) or hold the item and say what is missing. Patches and texts are written by the writer gate's model (Claude Fable 5.1, else Claude Opus 5.5, while Fable 5.2 access is constrained; never Gemini). Councils run one critic per round from another model family, at most three rounds; prose rounds are cut-only with a reader test (user, 15 Dec).
   Second family = the family that actually did the work (user rule: a second model family reviews every security item): check the finder's and verifier's transcripts (model of each assistant message, on aws2 /srv/lanes/<lane>/out.jsonl); a lane configured for Fable or GPT often ran mostly on the Gemini fallback. If both were effectively the same family, hold the item until a cross-family review (<lane>-XFAM) confirms it.
   Kind follows demonstrated impact (user, 14 Dec, after the #11350 mistake): a tag is sec or bug only by the four grounds under the project's threat model; security support, a QSB, tracker folder, rarity or opt-in status lower the priority, never the kind; an issue and its fix PRs share the tag; never tag below a maintainer's security label without a stated reason.
   Who wrote it (user, 14 Dec: Gemini never writes what we submit or what users read): before posting or publishing, check the model that wrote each part (lane SUMMARY.md and transcript). Submitted code, submitted prose and user-facing docs (proof READMEs, advisories, WORKAROUNDS, README and docs pages) must be written by the writer gate's Claude model. Anything a Gemini model wrote there goes back for a rewrite first. A judge session that is itself running as a Gemini refusal fallback posts and publishes nothing; it holds the item with that reason.
   Model disclosure (user, 14 Dec: "always disclose fully which models used for all steps in all issue/PRs"): every issue and PR body ends with one plain sentence `Written with AI assistance: <what the AI did and what was checked by hand>.` (on a PR also naming the models that wrote the code and the text and those that reviewed them, taken from the judged per-step table on the proof page; user, 16 Dec: "it's still useful to say which models on the PRs"; check that the models named match that table), and the proof page it links lists the model for each step (finding, verification, patch, review, text; every model that did part of a step, fallbacks included), taken from the lanes' SUMMARY.md model records and the transcripts' model mix on aws2 (/srv/lanes/<lane>/out.jsonl), never from memory (user, 15 Dec: "One sentence + proof page"); a comment ends `Written with AI assistance (<steps and models>).` Items written before 15 Dec may keep the older `Models used:` line followed by `Written with AI assistance.`
   Commits and traces (user, 15 Dec): tests go in their own commit(s), never in the fix commit (`qubes-code-quality` C4.7); trace folds quote only the decisive lines, with the full logs on the proof page (`qubes-description-quality` D2.6). Rework of items we already submitted is not paced (user, 16 Dec: "we want all already submitted brought to the same standard, no pacing on that").





4. Post or edit once. Sign commits with C639016166787AC6. Send mail with `/home/user/perf2/mail/hsend.py`, holding
   the lock `flock /tmp/opencode/completion-20261212/.mail.lock`, with `hydroxide-serve.sh` before and
   `hydroxide-restore.sh` after, even on failure. Log every public action with
   `/tmp/opencode/completion-20261212/log_action.sh`.
5. Write `done/<id>.md` (what was posted, URLs, what you changed and why) or `held/<id>.md` (why not, and what would
   unblock it). Never post on Matrix; the orchestrator does that.

## Field `priority` (16 Dec)

`"priority": "maintainer"` marks an item that answers a maintainer's review or question on our code (user, 16 Dec: "try to minimize latency on replies to maintainers when they review code, like have those tasks on top of the backlog but don't compromise on the quality of anything"). The pre-judge launcher judges those first, each in a judge of its own (and past its lane cap if needed), and the apply loop applies them first. The checks are the same as for every other item.
