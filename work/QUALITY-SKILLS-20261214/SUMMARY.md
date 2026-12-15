# QUALITY-SKILLS-20261214: summary

Two new skills define, in checkable rules, the code and the descriptions a Qubes maintainer would write and accept. `qubes-code-quality` covers the change. `qubes-description-quality` covers PR texts, issues and replies, and ends in a hard filter against unfiltered LLM output, the point Marek raised on 14 Dec. The rules come from Qubes' own documents, from what maintainers said on our 36 PRs and 16 issues with human feedback, from the six merged PRs of another AI-assisted Qubes contributor, and from 13 other projects' policies (sources in RESEARCH.md).

STATUS is `done`. Nothing was posted, pushed, mailed or sent to Matrix.

## What the data showed (FEEDBACK-ANALYSIS.md)

- **Length.** Merged QubesOS PRs have a median of 190 visible words and no folds. The other AI-assisted contributor's merged Qubes PRs have a median of 177. Our 119 open QubesOS PRs have a median of 394 words plus 10 KB of folds, and the newest ones (13-14 Dec) a median of 494 words and 15 KB.
- **The trend is upward.** Descriptions got longer after the first "hard to read" comments (3 Dec and 10 Dec). The cause is our own rules: they asked for "full verbatim traces of every run" in every PR and called length targets "guidance, not hard caps".
- **Six threads** called our text hard to read or AI-like, and none asked for more detail.
- **Twelve PRs** drew a maintainer request for another design or layer, 9 PRs were unwanted or out of scope, and 5 broke or skipped what users run.
- **The headline merge count is inflated.** 96 of the 110 merged PRs are unrelated older work. In the audit itself, 14 of 173 PRs were merged (8 of 138 on QubesOS), each within 0-3 days.

## What was created

| Path (lane dir on the lab host) | What it is |
|---|---|
| `skills/qubes-code-quality/SKILL.md` | Code skill: 0 definition of good code; C0 whether to send at all, C1 understand first, C2 repository style, C3 size and shape, C4 tests and proof, C5 commits, signing and identity, C6 review and revisions, C7 mailing-list patches; a 16-row final check (C8); source keys. 150 lines. |
| `skills/qubes-code-quality/references/repos.md` | Exact CI test, lint and format commands, test layout, commit-message style and maintainer notes for 22 repositories, read from the upstream default branches and Qubes' shared CI templates. |
| `skills/qubes-description-quality/SKILL.md` | Description skill: 0 definition; D1 the filter (fact list, placement, one example, cut pass, comparison with merged PRs); D2 PR bodies with hard budgets; D3 issues with per-heading budgets; D4 priority and security grounds; D5 replies and cover letters; D6 the 14-point hard filter with a word counter; source keys. 149 lines. |
| `skills/qubes-description-quality/references/templates.md` | The qubes-issues templates verbatim, what each applies, the form hints, budgets per heading. |
| `skills/qubes-description-quality/references/examples.md` | Six models: merged bug-fix PR, filtered security PR, filtered minor issue, an issue pointing to its PR, a revision reply, an answer with a reference. |
| `skill-patches/*-1-steer.patch` | Required edits to `qubes-maintainer-review` and `clear-human-communication`. Length targets become hard limits with a pointer to the new skill, and "full traces in every PR" becomes "complete traces in the proof folder, at most two folded excerpts". The #484 "good" example is replaced by the filtered one. A stale `perf(<component>):` prefix rule that contradicted the title-suffix rule is fixed. |
| `skill-patches/*-2-trim-copied-rules.patch` | Optional, applied after the steer patch. Removes the AGENTS.md rules copied verbatim into both skills (Matrix, media, LFS, title suffix, blocks and others) and leaves a one-line pointer. clear-human-communication goes from 31.7 to 17.5 KB and qubes-maintainer-review from 62.8 to 47.7 KB. |
| `wiring/*.patch` + `wiring/README.md` | One added line each in CLARITY, REVIEW, PROOF, KIT, ISSUE-FIX and EXP rules, BRIEF.md, the judge queue README (step 3, the judges' rules), and both AGENTS.md files. |
| `wiring/optional-reconcile-traces-and-limits.patch` | Needs the user's approval (see Decisions). |
| `RESEARCH.md` | Every source with its URL, at most one short quote, what it requires, and which rule it feeds. Also the per-repo practice summary and four tensions. |
| `FEEDBACK-ANALYSIS.md` | Counts, patterns with links, the length trend, the comparison with the other AI-assisted contributor, and four before/after rewrites (core-admin#1029 853→225 words, #1006 585→173, qubes-manager#484 401→130, qubes-issues#11331 466→213). |
| `GAP-REPORT.md`, `gap/issues/*.md` | 12 open PRs and 8 open issues checked against C8 and D6, and filtered rewrites of the 8 issues (225-296 words each, from 319-616) for a judge to decide on in-place edits. |
| `raw/repo-practice.txt` | The raw per-repository survey output, with its boot_id and time (host name scrubbed). |

## Design choices

1. **Two skills, split by what a judge checks, not by artifact.** The code skill pairs with the review judge (REVIEW-RULES, the maintainer-view pre-review). The description skill pairs with the clarity judge (CLARITY-RULES). The issue side lives in the description skill, not in a third skill and not in the existing ones. Issues and PR bodies fail the same way in our data, so one filter (D1, D6) serves both, and a second copy would drift. The existing skills already carry 94 KB, mostly copies of AGENTS.md rules, which is part of why agents pasted everything. Adding the issue rules there would have made that worse.
2. **The steer is built in as hard limits plus placement, not "write less".** Every fact still has a home (visible, fold, proof folder), but only six reasons earn a visible sentence, and the counts are measurable (the D6 counter is the one used for the analysis). That reconciles Marek's steer with the user's rule that important information isn't cut: it is placed. Budgets come from the merged PRs in our own data.
3. **Per-repository commands in a reference file, not in the skill.** They change with CI templates. The skill points to them, and each entry is dated.
4. **Existing skills patched, not copied.** The two steer patches fix the conflicts. The trim patches are optional because they remove text some agent may rely on, even though AGENTS.md carries it already.
5. **Every rule cites its source** with a key that the skill's source table resolves to a URL, a maintainer comment link, or our data (FA). A script checked that all 73 rules have a marker and every key is defined.

## How to install (orchestrator)

1. Copy `skills/qubes-code-quality/` and `skills/qubes-description-quality/` (with `references/`) into the skills root on the workstation (next to `qubes-maintainer-review/`, under `~/.omo/agent/skills/`) and into the lane hosts' skill roots (on aws2, `/root/.omo/agent/skills/`).
2. Apply `skill-patches/qubes-maintainer-review-1-steer.patch` and `skill-patches/clear-human-communication-1-steer.patch` (`patch -p1` from the skills root). Optionally apply the two `-2-trim-copied-rules.patch` files after them. All four were dry-run and applied on copies of the input skills, and the results match.
3. Apply the ten `wiring/*.patch` files to the orchestrator's rule files and both AGENTS.md files (targets in `wiring/README.md`).
4. Add both skill directories to `ops_sync.py` and `RESUME.md`, as the resumability rule requires for every new skill.
5. After the user approves, apply `wiring/optional-reconcile-traces-and-limits.patch`.

## Decisions for the user or orchestrator

1. **Trace volume and size limits (needs the user).** AGENTS.md 6a, workspace AGENTS.md section 3 and BRIEF.md still say every PR carries the full traces of every run and that there are no size limits. Marek's steer and the data say that produces unfiltered output. The optional reconcile patch keeps the complete traces published and linked, folds at most two decisive excerpts, and makes the skill's limits hard. Until it is applied, the new skills and those rules disagree.
2. **Title suffix outside QubesOS.** Qubes maintainers asked for `[kind:priority]`. On mirage/qubes-mirage-firewall the squash merge copied it into the commit history (`80bdb88`). The suggestion is to use it on QubesOS/* and on projects that ask for it. The skills already keep it out of commit subjects (C5.1).
3. **`Co-authored-by: sisyphus-dev-ai` in upstream commits** (4 of 13 sampled commits). It names an internal tool. The suggestion is tracker-only: C5.3 says so, and the workspace rule that asks for it should say "tracker branch only".
4. **Lab qube names.** PROOF-RULES asks for throwaway qubes named `e2e-<lane>-*`, and those names, with lane IDs, show up in 10 of the 20 sampled public items, in traces that can't be renamed afterwards. Every lane now boots its own private lab, so role names (`work`, `vault`, `test-hvm`) are safe. The suggestion is to change that line in PROOF-RULES and ISSUE-FIX-RULES (C4.4 already asks for it).
5. **Labels.** qubes-issues#11413 and qubes-dist-upgrade#26 carry `sec` for a denial of service, and EXP-RULES treats DoS-only as non-security. The priority judge should decide.
6. **Projects that forbid AI-written text** (QEMU, LLVM descriptions, Gentoo, NetBSD). C0.5 keeps non-security work in the tracker. Security fixes follow the AGENTS.md exception, and the judge reads the project's policy first.

## What was not covered

- The Fedora AI policy page sits behind an anti-bot wall and wasn't read. The Xen CODING_STYLE came from the GitHub mirror for the same reason.
- The commands in `references/repos.md` were read from CI files, not executed. The qubes-builderv2 lab clone is shallow, so its commit style is unmeasured.
- The gap report checks the 12 PRs' descriptions in full and their code from diffs and commit metadata (sizes, subjects, trailers, bundled changes). It is not a line-by-line code review. Priority and label decisions are left to the judges.
- The other contributor's PRs: search refused that login, so six were taken from recent merged commits.
- The rewrites use only facts already in the posted texts. Where every verbatim line carried lab names, the rewrite states the result in a sentence instead. A re-run with role names would restore the verbatim lines.

## Models

All of this lane's work (research, analysis, skills, patches, gap report and rewrites) ran on `anthropic/claude-opus-5-5` (`lane.conf`). No step was declined and no fallback model was used. The skills are prose written for agents and judges. Their example texts were written to the same filter they define and contain no lab host names, IPs, lane IDs or audit IDs. Before any of it is reused in a public post, the Opus 5.5 prose rule and the independent clarity judgement still apply.

## Verification done

- YAML frontmatter of both new skills, and of both existing skills after the patches, parses with PyYAML. Each `name` matches its directory.
- All 15 patches pass `patch -p1 --dry-run` on the current copies: 10 wiring, 1 reconcile, 4 skill patches, the skill patches applied in order.
- Every `C*` and `D*` rule line has a source marker, and every source key resolves in the skill's table.
- Word counts in FEEDBACK-ANALYSIS.md, GAP-REPORT.md and `gap/issues/` use the D6 counter shipped in the description skill.
