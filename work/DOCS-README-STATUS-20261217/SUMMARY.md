# DOCS-README-STATUS-20261217: summary

Three fix-status rows of the tracker README now match the upstream state of 17 December 2026, and two wrong facts about Wyng in `advisories/UPSTREAM-STATUS.md` are fixed. Nothing was pushed: `docs_publish.py` publishes `docs.patch`.

## Files in this lane dir

| File | What it is |
|---|---|
| `patch.diff` | The change, made against tracker `main` at f3a27e56; `git apply --3way --check` passes on a clean tree |
| `docs.patch` | The same bytes as `patch.diff` (sha256 5f01f975...), because `docs_publish.py` reads `docs.patch` |
| `commit-msg.txt` | Commit message: style-checked and reviewed in its own council item |
| `PLAN.md`, `NOTES.md` | The plan, and the source and check time of every stated fact |
| `BASE.txt`, `FILES.txt` | Base commit and changed files |

## What changed

| Where | Before | After |
|---|---|---|
| README line 69, USB keyboard choice | Issue and PR links with no state | #11408 (closed as completed); anaconda-addon#30 (merged on 16 Dec 2026, no R4.3 package yet) |
| README line 148, Wyng | The maintainer "opened #311 with a mitigation" | He closed #311 on 13 Dec after patching the `08beta` and `09alpha` branches. Both now require `--encrypt=off` for unencrypted archives. No release has the fix yet; the newest tag is `v0.8.1`, from May |
| README line 166, ISO builder and `qvm-create-windows-qube` | #11391 (reopened on 15 Dec); open PRs builderv2#273 and qvm-create-windows-qube#102 | #11391 (closed as completed), #11392 (open); fepitre's builderv2#275 (merged on 16 Dec 2026) replaced our #273; open PR qvm-create-windows-qube#102 |
| README line 578 | - | Link definition for qubes-builderv2#275 |
| UPSTREAM-STATUS.md line 132, Wyng entry | Commits 736a4b1654 and b0e1597237 given for both branches | Those two for `08beta`, and a25784208b for `09alpha` |
| UPSTREAM-STATUS.md line 321 | Link to github.com/tasket/wyng-backup/issues/311, which answers 404 | Link to the Codeberg issue, as the README and the status JSON already had |

No other line changed (2 files, 6 insertions, 5 deletions). The rest of each row and the README conventions stay as they were: reference-style links, the state in parentheses after each link, and the spelling "favor".

## What the council found on UPSTREAM-STATUS.md (round 1 of UPSTREAM-STATUS-20261217)

That round was clean, with no blocking point. Its 37 cuts only change style, so I didn't apply them: the brief allows only factual fixes on that page. The reader asked five questions in answer 5:

- Counts: they are consistent. Each heading matches its entries, and the per-state sums match the summary table (11, 3, 19, 13, 36 and 16, 98 in all).
- Whether the linked sources support each status: I checked the entries behind the three rows. This found the two Wyng errors above, both fixed. The entries for anaconda-addon#30, builderv2#275 and #273, and #11392 with #102 match upstream. The claim of the USB entry that the package is in R4.4 development testing holds: #11408 carries the label `devel-host-cur-test`, which the builder bot sets.
- "No reaction yet" lists two issues where marmarek set `P: minor` (#11374, #11387) and one where andrewdavidwong reopened #6733. None of the three has a maintainer comment, and the entries state those actions. That makes it a wording question about the definition, not a wrong fact. A suggestion for the status lane: "Reported, and no maintainer has answered yet."
- "Fixed upstream" holds two builder fixes that exist only in the builder's git tree, while the definition lists releases and packages. The copy-out entry already says that the builder runs from its git tree, so this is wording too. A suggestion: add "or the git tree of qubes-builderv2, which runs from it" to the definition.
- Stable versus testing: a presentation question, so no change.

## Council on this lane's texts

| Item and round | Critic | Result | Outcome |
|---|---|---|---|
| DOCS-README-STATUS-20261217 round 1, `patch.diff` | GPT 6.3 Astra (cut and reader) | clean | 2 of 3 cuts taken (one with "branches" kept), 1 rejected |
| DOCS-README-STATUS-20261217 round 2, `patch.diff` | GPT 6.3 Astra (cut and reader) | clean | 0 of 4 cuts taken; `patch.diff` is byte for byte this round's artifact |
| DOCS-README-STATUS-20261217-MSG round 1, `commit-msg.txt` | GPT 6.3 Astra (cut and reader) | clean | 3 of 4 cuts taken |
| DOCS-README-STATUS-20261217-MSG round 2, `commit-msg.txt` | GPT 6.3 Astra (cut and reader) | clean | 0 of 4 cuts taken; `commit-msg.txt` is byte for byte this round's artifact |

Every point has its answer in that round's `RESPONSES.md` (under `/srv/lanes/council/<item>/round-N/` on aws2 and `COUNCIL/<item>/round-N/` on aws). The commit message has its own council item, because `docs_publish.py` reads the newest round of `<lane>` and `<lane>-[A-Z]`, so the patch's clean round 2 stays the record it finds.

## Checks

- style-check `--kind issue` on README.md: 0 failures, 5 warnings, the same as on the base, with only the word count changed. All five are W11 identifier density at lines 52, 293, 295, 297 and 301, in text this patch doesn't touch, and the brief keeps every other line.
- style-check `--kind issue` on UPSTREAM-STATUS.md: 0 failures, 1 warning, the same as on the base. It is W11 on the `qubes-open` entry title, which the status lane kept because the finding is about those names.
- style-check `--kind commit-msg`: 0 failures, 0 warnings. I re-read its two low prompts and kept the text. W3 flags "has the fix", which is the plain wording. W7 flags "It", which refers to the subject of the sentence before.
- render_md.py `--check`: README.md has 0 errors and the same 12 warnings as the base (long table rows and long link runs in rows this patch doesn't touch). UPSTREAM-STATUS.md has 0 errors and 0 warnings. The brief asked for 0 warnings, but these 12 predate the patch and clearing them would mean rewriting other rows.
- Screenshots of the three edited rows and the edited Wyng entry at 1280 and 390 px, in light and dark: 16 images in `/srv/lanes/DOCS-README-STATUS-20261217/render/shots/` on aws2, plus a fresh pair after round 1. I looked at them all, and the cells wrap like the neighbouring rows.
- Duplicates: this is a tracker docs edit, not a PR, issue, comment or mail. No other lane has an unpublished `docs.patch` on these rows, and no judge-queue item covers them.
- style-check on this SUMMARY.md fails on model names, run IDs, host names, paths and the missing disclosure line. That is expected for an internal lane record, which names them so the orchestrator can find things and is never posted.

## Follow-ups (not in this patch, because the brief keeps every other line)

1. README line 62, the intro of section 1b, says "All five are still open upstream (checked 15 December 2026)". On 17 December only two are open: #11406, whose fix anaconda#43 is approved but not merged, and #11407, whose fix #255 is under review. Maintainers closed #11404 and #11408, and the copy-out fix landed as fepitre's qubes-builderv2#276, merged on 16 December, with our #274 closed. Suggested text: "Two are still open upstream, [#11406][i11406] and [#11407][i11407] (checked 17 December 2026)."
2. README line 70, the copy-out row: its upstream cell lists only our closed qubes-builderv2#274. Suggested text: "[qubes-builderv2#274][pr-qubes-builderv2-274], closed in favor of fepitre's [#276][pr-qubes-builderv2-276] (merged on 16 Dec 2026)", plus a link definition for #276.
3. README line 66, the RPM keys row: #11404, qubes-anaconda#42 and qubes-qubes-release#38 are closed, and the upstream cell doesn't say so. The row already says that #254 was merged.
4. Advisory 55, status line 3, gives 736a4b1654 and b0e1597237 for both Wyng branches, but `09alpha` has a25784208b.
5. `docs_publish.py` reads `docs.patch`, not `patch.diff`, and writes its own commit message ("docs: rewrite readme-status-20261217 for clarity" with a models line) instead of using `commit-msg.txt`. To use the reviewed message, pass `commit-msg.txt` by hand.

## Model record

| Step | Model |
|---|---|
| Upstream checks, edits, PLAN.md, NOTES.md, the RESPONSES.md files, the commit message and this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) on every turn of this lane; the session file shows no other model and no refusal fallback |
| Council critic, cut and reader, in all four rounds | GPT 6.3 Astra (`openai/gpt-6.3-astra`) |
| Style, render and apply checks | style-check, render_md.py and git, no model |
