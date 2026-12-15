# PLAN: EXP-U45-02-FABLE-A2, texts for the split_gpg import-prompt PR

Author of this plan and the texts: anthropic/claude-opus-5-5 (writer gate at 21:31 UTC on 15 Dec: Fable 5.2 unavailable).
Target: new PR on QubesOS/qubes-ansible-collections, title `split_gpg: ask before a client imports keys into the vault [sec:low]`.
Code unchanged and not part of this plan: commit a86acc0099e3 (tree 0713fb8ded7d) on main 71aa2456e238, whose shape round
(EXP-U45-02-FABLE round 3) was clean. Upstream main is still 71aa2456 (git ls-remote, 21:4x UTC).

## Problem

The queued body puts a testing paragraph in the visible description (406 visible words). Marek's steer of 15 Dec rules
that out: the visible part is a concise what and why for the package maintainer, and testing goes in its own fold. The
writer lane's transcripts are on a host that is gone, so the body and the proof README are written again here.

## Facts and where they go (V visible, T bold Testing fold, F trace folds, P proof README, X drop)

- V: the playbook's policy lets every client add keys to the vault's keyring with no dom0 prompt; without the playbook,
  dom0 denies the call.
- V, grounds (D4.1): the attacker controls one configured client; the boundary is the vault, a separate qube that the other
  clients use to check signatures; shown: `git verify-commit` in another client returned 0 for a commit signed with the
  attacker's key, while gpg warned that the key isn't certified (Qubes OS 4.3.2); precondition: the playbook is optional
  and `qubes-ansible-setup` is in no R4.3 repository.
- V, cause and fix: `allow` plus a vault that imports without asking; `ask target=<vault>` as qubes-gpg-import-key(1)
  describes; no `default_target=` because the split GPG docs warn against preselected targets; `qubes.Gpg` keeps `allow`
  because the vault handles client approval itself; existing setups get the rule on the next playbook run.
- T: packages built from main and the branch with the repository's spec; results of the four arms (main, branch with
  Cancel and with OK plus normal use, main again, no rule); the new check fails with the old rule and passes on the branch;
  the whole tests/test.yml failed on this machine on main and on the branch alike, in split SSH steps; lint unchanged;
  untested: only Fedora 44 qubes, calls naming the vault are denied before and after; the screenshot; the proof link.
- F: the eight trace folds of the queued body, byte for byte (setup and no-rule run, main, branch, main again, check with
  the old rule, check on the branch, whole test.yml, lint).
- P: build hashes, versions, KSM state, step list, earlier failed attempts, the other two screenshots.
- X: the lane and council history.

## Options

A. Three short visible paragraphs (problem, grounds, cause and fix; about 150 words), then the bold Testing and
   verification fold with the test summary and the one screenshot, then the eight trace folds unchanged, then the
   `Models used:` line and `Written with AI assistance.`.
B. The commit message body as the visible text plus a grounds paragraph (D2.1 allows reusing the commit body). It is the
   shortest to write, but the grounds then repeat the commit's first paragraph, and the commit body says nothing about the
   precondition or what was shown, so the maintainer reads the same idea twice.
C. The queued body with only its testing paragraph moved into the fold. Least change, but its grounds paragraph leans on
   "the run below", and the visible text would still carry the caption and image above the folds.

## Maintainers' preference, with evidence

A. Marek, status room 15 Dec 16:58-17:13 UTC: "concise description what the change (is supposed to) do and why", "The
target audience is maintainer of the package", and testing information "should not be mixed with the actual description";
his example of what to avoid is our core-admin-linux#251. This repository's merged PR bodies are empty or five words
(repository guide, section 6), so the visible text stays as short as the security grounds allow (D4.1 and the user's
14 Dec rule on grounds). ben's [core-admin#1037](https://github.com/QubesOS/qubes-core-admin/pull/1037) (merged 15 Dec) is two sentences and a `For:` line. The skill's rewritten
security example (core-admin#1029) carries its grounds in two sentences. The proof README keeps its structure (point
first, result table, environment, packages, steps, screenshots, CI and lint, scope) with every fact and number unchanged,
written again in my words; it was checked against the logs on 15 Dec (repo check, versions, hashes, run outcomes, screenshots).

## Duplicate check (15 Dec, 21:4x UTC)

QubesOS/qubes-ansible-collections has PRs #1 to #4 and no issues in any state (anonymous API and `git ls-remote`); open
PR #4 doesn't touch `split-gpg.policy.j2` or `verify-split-gpg.yml`. `GpgImportKey org:QubesOS`: 21 results, none about the
collection and none newer than 2 Nov. Ours: nothing on this rule in `tracker/docs/submissions.md` (20:54 UTC), the GitHub
snapshot (20:39 UTC) or the judge queue apart from the held EXP-U45-02-FABLE and the finder's held item it superseded.

## Records behind the `Models used:` line

- Finding: aws2 `/srv/lanes/EXP-U45/out.jsonl`, assistant messages by model: Gemini 4 Neon 369, Gemini 4 Carbon 174,
  Claude Opus 5.5 171.
- Verification: aws2 `/srv/lanes/EXP-U45-ver/out.jsonl` and `attempt-1` to `attempt-7`: Claude Opus 5.5, Claude Fable 5.2
  and GPT 6.3 Astra, each with turns that completed.
- Patch and tests (lane EXP-U45-02-FABLE, transcripts on the lost host): its SUMMARY.md model record and the council round
  records on the lab host (`COUNCIL/EXP-U45-02-FABLE/round-1` author claude-fable-5-1, rounds 2 to 7 author
  claude-opus-5-5): patch by Claude Fable 5.1 and Claude Opus 5.5, tests by Claude Opus 5.5.
- Review: critics recorded in those rounds (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5) and in this
  item's rounds (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon).
- Text: Claude Opus 5.5 (this lane, aws2 `/srv/lanes/EXP-U45-02-FABLE-A2/out.jsonl`, every assistant message claude-opus-5-5).

## Decision

Option A, as all three critics chose in round 1, with their changes (round-1/RESPONSES.md): three short visible
paragraphs with no fact twice (what users see and what changes; grounds with the configuration precondition and one
shown clause; cause and the three design choices), no next-run sentence and no repository-availability clause in the
visible text; the bold Testing and verification fold first (D2.6 markup) with the check described as covering the
reverted-fix tree; the eight trace folds unchanged and audited against the logs; trailer last. The proof README keeps its
structure and facts, with fewer possessives and passives, and passes style-check and the render check before queueing.
