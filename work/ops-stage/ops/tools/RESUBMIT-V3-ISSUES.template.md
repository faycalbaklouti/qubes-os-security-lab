TASK: Bring our open issues {ISSUES} up to the standards the user set on 15 Dec 2026 ("in general we should try to bring all past PRs to the best known current standards"; 16 Dec: "we want all already submitted brought to the same standard, no pacing on that"), as their author. A judge applies each text in place. This is executable work, not a context handoff.

INPUTS (lab host `ssh aws`, R = /srv/qubes-lab/runs/completion-20261212)
- Each issue as it is now: title, body, labels, every comment and its edit history, linked PRs (read anonymously through the GitHub API).
- The proof folders and lane folders the issue links; the tracker clone at /srv/qubes-lab/tracker; R/RESUBMIT-ATTRIB/attribution.json (which models did each earlier step); R/SEC-KIND-XFAM/final/ (confirmed kind changes).
- An earlier rework of the same issue (R/RESUBMIT-ISSUES-*/ISSUE-<repo>-<number>/, written to the 14 Dec rules) may supply facts and checked claims. Never reuse its text.
- Skills: qubes-description-quality (D0, D3 issues, D4 grounds, D6), clear-human-communication, qubes-submission-council.

THE STANDARD (every text you hand over meets it)
- The body is written by `/srv/lanes/prose_writer.py --item {LANE}-<repo>-<number> --kind issue --repo <owner/repo> --facts FACTS.md --example ex1.md --example ex2.md --example ex3.md --out body.md`, in a clean context. Its examples are three issues from the same repository that people other than us wrote and maintainers answered; for QubesOS/qubes-issues, issues filed with the same template. Then run one cut-only prose round, `python3 /srv/lanes/council.py --item {LANE}-<repo>-<number> --round 1 --kind prose --repo <owner/repo> --author <the model you run on> body.md`, on aws2. Take its cut text, restoring only a required fact a cut removed. Run at most three rounds; if round 3 still blocks, stop this issue with the reason.
- FACTS.md holds one line each: what the user sees, who hits it and when, the steps a maintainer can paste, expected and actual (observations), the cause pointer (one permalink), the workaround, affected releases, our PR that carries the fix, the proof page, and for a `sec` issue the four grounds (who the attacker is and what they control, which boundary is crossed, the precondition and how common it is, what was shown).
- QubesOS/qubes-issues: the six template headings exactly (### Qubes OS release, ### Brief summary, ### Steps to reproduce, ### Expected behavior, ### Actual behavior, ### Additional information). The title states the symptom, has no `component:` prefix and ends with `[<kind>:<priority>]`.
- When our PR carries the fix and is open, the issue stays short and points to it; the PR carries the explanation (maintainers' steer, 12 Dec).
- A `sec` issue opens its Brief summary with the four grounds. A `bug` or `perf` issue carries no security-grounds paragraph (D4.9).
- Additional information points; it doesn't narrate. When the issue claims a live result, one fold holds the decisive lines of the observed trace, and the full logs stay on the proof page.
- Never change a sentence a person has quoted in a comment: keep it word for word. Skip an issue whose finding maintainers dispute with no decision yet: write nothing and say so. Don't add mentions to issues that are already open.
- The body ends with one true sentence `Written with AI assistance: <what the AI did and what was checked by hand>.`. The proof page lists the model for each step; record the steps and models in the item's `models` field (earlier steps from attribution.json, `unknown` where it says so, the text by the writer model prose_writer.py reports).

WORK, for each issue: R/{LANE}/ISSUE-<repo>-<number>/ with FACTS.md, body.md, title.txt (only when the title changes), the style checker's output (`~/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo <owner/repo> --title "<title>" body.md`, no FAIL, one sentence per WARN) and the council record path. Then queue one item as R/JUDGE-QUEUE/items/{LANE}-<repo>-<number>.json with these fields (the apply tool refuses an item without them):
   {"id": "{LANE}-<repo>-<number>", "lane": "{LANE}", "kind": "issue-edit", "target": "<owner>/<repo>#<number>",
    "title": "<the title as it should read>", "planned": ["<absolute path of body.md>", "<absolute path of title.txt, only when the title changes>"],
    "body_file": "<absolute path of body.md>", "title_file": "<absolute path of title.txt, only when the title changes>",
    "council_record": ["<COUNCIL dirs>"], "proof": "<tracker permalink>", "models": {"finding": "...", "verification": "...", "text": "..."},
    "not_before": "", "notes": "what the judge must know, including quoted sentences you kept word for word"}

DELIVERABLE: lane dir R/{LANE}/ with one folder per issue, SUMMARY.md (table: issue | written or skipped and why | council result | queue item) and a one-line STATUS written last.
CONSTRAINTS: no GitHub credentials: never post, edit or comment; don't start subagents (council.py and prose_writer.py are allowed); never post on Matrix. If you decline a text, say which.
STOP WHEN: every listed issue has a council-clean text in a queue item or a recorded reason, and your final message (the table) is sent. Print `WORKING: {LANE} - <phase>` before long passes.
