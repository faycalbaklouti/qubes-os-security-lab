# DOCS-PROOF-QI4-20261221 lane notes

skills loaded: clear-human-communication qubes-description-quality qubes-code-quality qubes-submission-council 2026-12-21T09:09:16Z (reloaded after the declined first attempt; model claude-opus-5-5)
base commit: 5d6126390bf469a11611472f1982ec12f3216ced (tracker HEAD on the lab host and in the clone)

## Writing and checks (2026-12-21T09:37:34Z)
- New file: proofs/xenproject__xen__pt-irq-device-intx-bounds/README.md (folder name checked free and not ignored: git check-ignore exit 1).
- Trace excerpts filled by script from trace48@583df300 (lines 201-206, 259-260, 460-465); all three blocks EXACT, no trailing whitespace.
- Upstream heads re-checked with git ls-remote at ~09:20Z: staging 4d908c5ec8, stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b, stable-4.22 59e7e39179, all unchanged since the 21 Dec recheck.
- style-check --kind issue: 0 failures, 0 warnings. INFO (low): S3 "is compromised" (topic subject, kept), W7 "It" (antecedent is the previous main clause's subject, kept), S2 "That range" (two-word subject, detector misparse), W3 "did every step" (kept).
- First draft had 16 FAILs: missing closing disclosure sentence, model names in the visible model table and in a link path (fable-5-2 review), and the phrase "nested lab". Fixed by the closing disclosure sentence, the model table inside a <details> fold (style_check masks folds, as DOCS-999-ROOTCAUSE did), reference links for review paths defined inside the fold, and rewording the setup sentence.
- render_md.py --check: 0 errors, 0 warnings (two unbreakable-URL table-cell warnings and one for a review link fixed with reference links).
- Screens looked at: desktop light and dark (folds closed), desktop light with folds open, phone light and dark in four segments. Fixed: cramped results table on phone (labels, "Bind returns" column), status table scrolling sideways on phone (security@ address in a code span replaced by "the Xen security team").
- shortstat before council round 1: 1 file changed, 123 insertions(+)

## Council (2026-12-21T09:50:27Z)
- Round 1 (prose, docs.patch, context README.md and three screenshots): critic and reader openai/gpt-6.3-astra, 17 cuts, lead restated, RESULT clean. Responses in round-1/RESPONSES.md.
- Round 2: critic and reader openai/gpt-6.3-astra, 12 cuts (5 accepted, 7 rejected with reasons), lead restated, RESULT clean. Responses in round-2/RESPONSES.md.
- Final README = round-2 input + accepted cuts + one reader-quoted deletion (checked by script). No round 3.
- Final: 1 file changed, 121 insertions(+)
0142c689ada56dab803018e76be4dd1df20733824db45632fb8f34e1dd49e863  /srv/lanes/DOCS-PROOF-QI4-20261221/docs.patch
aa7b36f9fb43abe69b81803a54fbd5bbc78f15f553e71197e4e67c4d133d9a3a  /srv/lanes/DOCS-PROOF-QI4-20261221/tracker/proofs/xenproject__xen__pt-irq-device-intx-bounds/README.md
