# Plan: publish audit U53 (Split Browser bookmarks) in the tracker, continued

Problem. Audit U53 checked an earlier code-review claim that bookmarks planted by a compromised disposable are a medium security issue in Split Browser 0.17.5. Two live runs and a script test confirmed the behaviour but showed no security impact. The writer lane that drafted the tracker pages stopped on an unreachable host after two council rounds, with six blocking points of the round-2 critic still open. This lane takes over its drafts, recovered byte for byte from that council's inputs, and finishes them.

Facts that bind the plan (checked on 16 Dec, not assumed):
- Neither finding meets the claim bar for a security issue. The persistent qube saved the planted bookmarks, but the tests showed no script result, and what opened were settings pages and the fresh disposable's own files; the user also has to pick the entry. So no advisory page.
- No tracker proof folder, `docs/submissions.md` row, GitHub snapshot item or judge-queue item covers split-browser.
- Two files of the drafts existed only on the lost host: `source-checks.log` and `harness/marionette-snippets.js`.
- The publisher applies docs.patch with `git apply --3way`, which can store a PNG past the LFS filter (seen by the U34 lane), so images stay in a separate media step.

Decision 1: where things go
- A. One proof folder `proofs/rustybird__qubes-app-split-browser__planted-bookmarks/` (runs in `kvm-guest/` and `bare-metal/`, shared `harness/` and `patch/`) and one audit notes page `docs/audits/exp-u53-2026-12-14.md`.
- B. An advisory page in `advisories/02-...` or `04-community-projects/`.
Choice: A, as both earlier critiques chose. B would put a finding without security impact among advisories, which the brief reserves for security findings.

Decision 2: screenshots
- A. Drop them. B. Keep the six, with every disposable name covered (browser title bars, rofi title bars, the Source field of the dom0 copy prompt), in the separate media step. C. Capture new ones (the labs are gone).
Choice: B. The UTF-8 spoof is visual, and the round-2 critic asked to keep the captures once redacted. Each image is viewed after the redaction.

Decision 3: disposable names in logs, tab dumps and excerpts
- A. Keep the names Qubes generated (the round-2 critic: conflicts with the rule against lab qube names).
- B. Role names by context (planting disposable, later disposable), decided line by line, which risks mislabelling.
- C. Neutral names `disp-1`, `disp-2` and so on, in order of first appearance in each run folder, applied by the same scrub to every file and excerpt.
Choice: C. The README states the rule, and a check confirms no `disp[0-9]` name is left.

Decision 4: the two lost files
- `source-checks.log`: run the checks again today (upstream heads of both repositories, the three commits applied to `3bf9c08` and their tree, the `sb.js` hashes) and publish them with today's date.
- Marionette snippets: A. extract them again from the driver, B. describe in words what Marionette did and point to the tab dumps and the two harness files already in the folder. Choice: B. The drivers stay out of the tracker pages as before, and every claim about these checks rests on the tab dumps.

Decision 5: corrections. Apply the six blocking points of the round-2 critique, each checked against the logs first: the HTTP control loaded in the browser-only check; the live runs saved https bookmarks but loaded pages over http only; the stock run sent 23 requests together, five of them the concurrency set; only the first run picked stored bookmarks in a later disposable; Split Browser asks for a notification, which isn't proof one was seen; disposable names (Decision 3). Apply the non-blocking points where the logs support them.

Decision 6: the model line keeps the tracker's current form ("Models used: ...", then "Written with AI assistance."), filled from the transcripts and council records, with timed-out critics left out.

Choice after round 1 (GPT 6.3 Astra, 4 blocking points, answered in round-1/RESPONSES.md): 1A, 2B, 3C with the role key in the README, 4A (the four snippets extracted unchanged into `harness/marionette-snippets.md`), 5 with each correction checked against its own source (logs, code or tracker pages), and a final check of the assembled pages on a clean clone, the media step included.

Reading order stays: README result first, limits, the UTF-8 part, folded excerpts, what ran where, reproduction, self-check, regression, the prototype patch, not tested, files. Audit page: result, findings and earlier claims, what was audited, how, one section per finding, what the independent check changed, clean list, not assessed.

What the readers of this tracker prefer: plain English with the outcome first, raw traces one click away, honest scope (tracker AGENTS.md section 4), and no sentence that reads as a security claim without evidence for one. Recent pages written the same way: `docs/audits/exp-u58-2026-12-15.md`.
