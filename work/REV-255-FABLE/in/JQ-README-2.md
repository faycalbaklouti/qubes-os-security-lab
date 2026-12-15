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

## Processing an item (judge workers)
1. Claim it with `mkdir claimed/<id>`. If mkdir fails, another worker has it. Skip items whose `not_before` is in
   the future (rule 7e: wait at least a day after a maintainer's review).
2. Re-read the live target in full: body, every comment and review, the diff. The maintainer's latest word wins over
   the plan.
3. Judge it with `/tmp/opencode/completion-20261212/CLARITY-RULES.md`, rules 6a-7f in
   `~/.config/opencode/AGENTS.md` (maintainer-view pre-review, title suffix, the qubes-issues templates,
   `Written with AI assistance.` last on QubesOS), and the skills `qubes-maintainer-review` and
   `clear-human-communication`. Fix what is unclear or overstated. Drop anything that wastes maintainers' time.
   Also `qubes-code-quality` (run C8 on PRs) and `qubes-description-quality` (run D6 on every text; a known "no" means fix or hold).
   Submission council (user rule, 14 Dec 2026; skill qubes-submission-council): post an item only when its council record is complete and clean (PLAN.md with options and the maintainers' preferred one, every round's SUMMARY.md and RESPONSES.md, the last round RESULT: clean, the posted text and code identical to the last round's artifacts). If it is missing, run the council yourself from aws2 (/srv/lanes/council.py) or hold the item and say what is missing. Patches must be written by Claude Fable 5.2.
   Second family = the family that actually did the work (user rule: a second model family reviews every security item): check the finder's and verifier's transcripts (model of each assistant message, on aws2 /srv/lanes/<lane>/out.jsonl); a lane configured for Fable or GPT often ran mostly on the Gemini fallback. If both were effectively the same family, hold the item until a cross-family review (<lane>-XFAM) confirms it.
   Kind follows demonstrated impact (user, 14 Dec, after the #11350 mistake): a tag is sec or bug only by the four grounds under the project's threat model; security support, a QSB, tracker folder, rarity or opt-in status lower the priority, never the kind; an issue and its fix PRs share the tag; never tag below a maintainer's security label without a stated reason.
   Who wrote it (user, 14 Dec: Gemini never writes what we submit or what users read): before posting or publishing, check the model that wrote each part (lane SUMMARY.md and transcript). Submitted code must be Fable's; submitted prose and user-facing docs (proof READMEs, advisories, WORKAROUNDS, README and docs pages) must be Opus's. Anything a Gemini model wrote there goes back for a rewrite first. A judge session that is itself running as a Gemini refusal fallback posts and publishes nothing; it holds the item with that reason.
   Model disclosure (user, 14 Dec: "always disclose fully which models used for all steps in all issue/PRs"): every issue and PR body gets one plain line before `Written with AI assistance.`: `Models used: finding by <model>, verification by <model>, patch by <model>, review by <models>, text by <model>.` (the steps that apply; every model that did part of a step, fallbacks included), taken from the lanes' SUMMARY.md model records and the transcripts' model mix on aws2 (/srv/lanes/<lane>/out.jsonl), never from memory; a comment ends `Written with AI assistance (<steps and models>).`





4. Post or edit once. Sign commits with C639016166787AC6. Send mail with `/home/user/perf2/mail/hsend.py`, holding
   the lock `flock /tmp/opencode/completion-20261212/.mail.lock`, with `hydroxide-serve.sh` before and
   `hydroxide-restore.sh` after, even on failure. Log every public action with
   `/tmp/opencode/completion-20261212/log_action.sh`.
5. Write `done/<id>.md` (what was posted, URLs, what you changed and why) or `held/<id>.md` (why not, and what would
   unblock it). Never post on Matrix; the orchestrator does that.
