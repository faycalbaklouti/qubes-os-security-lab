import hashlib
import json
import sys

L = "/srv/lanes/CLOSE-11414/"
R = "/srv/qubes-lab/runs/completion-20261212/"
PAGE = "proofs/QubesOS__qubes-core-admin__backup-restore-default-dispvm/README.md"
last_round, threads_checked, tracker_head, index_option = sys.argv[1:5]
assert index_option in ("A", "B"), index_option
planned = ["comment-11414.md", "comment-1033.md", "tracker-note.md", "tracker-note.patch"]
sha = {p: hashlib.sha256(open(L + p, "rb").read()).hexdigest() for p in planned + ["page-after-edit.md"]}

tracker_step = {
    "A": "3. Only after both are closed, publish the tracker note in one commit: `git apply tracker-note.patch` in the tracker, "
         "with the first commit subject of tracker-note.md section 5 (the second subject is not used). The council's arbiter "
         "round (round %s) chose this with all three votes: the index row goes out with the page edits, because the check rule "
         "names proof READMEs and advisories, and both the edited proof page and the row pass the checker. The other rows of "
         "the index are not part of this item (SUMMARY.md, follow-ups)." % last_round,
    "B": "3. Only after both are closed, publish the page edits alone: `git apply --include='%s' tracker-note.patch` in the tracker, "
         "with the first commit subject of tracker-note.md section 5. The council's arbiter round (round %s) decided that the "
         "index row waits: publish it with `git apply --include='proofs/README.md' tracker-note.patch` once "
         "`style-check --kind issue` on proofs/README.md reports no FAIL, or once the user has said that the index is checked "
         "row by row (SUMMARY.md)." % (PAGE, last_round),
}[index_option]

notes = [
    "We accept the maintainers' view and close our own issue and PR. Nobody asked us for anything else: marmarek wrote on the "
    "issue \"I'd say currently it works as intended\" and asked HW42 for an opinion, ben-grande wrote on the PR that he doesn't "
    "think the analysis is correct, and marmarek pointed the PR to his issue comment.",
    "1. Re-read both threads in full right before posting. This lane last compared them with its 15:19 UTC copy at %s: no new "
    "comment, review or event, both open, HW42 has not answered. If HW42 or anyone else has answered since, or a maintainer "
    "asked for something, post nothing and hold the whole item." % threads_checked,
    "2. Post comment-11414.md on the issue once and comment-1033.md on the PR once, byte for byte. Then close the PR (unmerged) "
    "and close the issue as not planned. Push nothing to the branch and leave both titles and bodies as they are.",
    tracker_step,
    "4. The patch was built on the two pages as they are at tracker commit %s, and it applies there as a whole and per file "
    "(scratch/applytest.log). After it the proof page must equal page-after-edit.md (sha256 in planned_sha256). If the closing "
    "day is no longer 14 December UTC, change the date in the status note and in the index row to the closing day. If the "
    "index got new rows meanwhile, replace only our row." % tracker_head,
    "5. Checker output for every text is in the lane dir under style-check/, each with the sha256 of the text it ran on (run "
    "again at 19:04 UTC): both comments 0 failures and 1 warning (S6 on the disclosure line, the list of steps and models the "
    "task requires); the edited proof page 0 failures (12 as published); index row and both commit subjects 0 failures, 0 "
    "warnings. NOTES.md has one sentence per warning.",
    "6. Models: every text was written by Claude Fable 5.2 (the lane's two transcripts; nine attempts on Claude Opus 5.5 at "
    "18:33-18:42 UTC ended in errors with empty output and changed no file). Critics in every round: GPT 6.3 Astra, Gemini 4 "
    "Neon and Claude Opus 5.5, each checked against its own session record. Rounds: plan 1; issue comment 2 and 5; PR comment "
    "3 and 6; tracker note 4, 7, 8 and the arbiter round %s. The last round of each text is clean, and no text has changed "
    "since its last round." % last_round,
    "7. The older body edit for the PR, TIGHTEN-POSTS-20261214-r09-QubesOS-qubes-core-admin-1033, is held by the orchestrator "
    "and stays unapplied.",
]
item = {
    "id": "CLOSE-11414",
    "lane": "CLOSE-11414",
    "kind": "close-with-comment",
    "target": "QubesOS/qubes-issues#11414 and QubesOS/qubes-core-admin#1033",
    "targets": ["https://github.com/QubesOS/qubes-issues/issues/11414",
                "https://github.com/QubesOS/qubes-core-admin/pull/1033"],
    "planned": [R + "CLOSE-11414/" + p for p in planned],
    "planned_sha256": sha,
    "council": R + "COUNCIL/CLOSE-11414 (rounds 1 to %s, each with SUMMARY.md and RESPONSES.md; the same on aws2 under "
               "/srv/lanes/council/CLOSE-11414; attempt-1-of-round-9-no-result is the first try at round %s, which ended "
               "without a result). PLAN.md, CONSTRAINTS.md, NOTES.md and SUMMARY.md are in the lane dir." % (last_round, last_round),
    "proof": "https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a909faa89b21127c2e16b6ed7f483a15e2a9ebfe/" + PAGE,
    "not_before": "2026-12-14T18:00:00Z",
    "notes": " ".join(notes),
}
json.dump(item, open(L + "queue-item.json", "w", encoding="utf-8"), indent=1, ensure_ascii=False)
print(json.dumps(item, indent=1, ensure_ascii=False))
