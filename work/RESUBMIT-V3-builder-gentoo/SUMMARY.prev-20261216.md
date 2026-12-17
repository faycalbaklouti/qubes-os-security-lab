# RESUBMIT-V3-builder-gentoo: summary

Lane run of 16 Dec 2026 (03:30-05:05 UTC). Writer model: Claude Opus 5.5 (`anthropic/claude-opus-5-5`); the writer gate found Fable unavailable at start. Nothing was pushed, posted or mailed.

| PR | Keep or rewrite | Commits | Diff against `main`, before → after | Tests | Proof | Queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-builder-gentoo#15](https://github.com/QubesOS/qubes-builder-gentoo/pull/15) `[sec:low]` | rewrite (Gemini-written code, four changes in one commit) | 1: `b13bab7`, tree `b6937a1adf93d5292b611e054cf9538627e04ef4`, unsigned | 2 files +13/-5 → 1 file +2/-8 | No unit tests or lint job in the repository. `bash -n`; shellcheck (9 findings on `main`, the same 9 on the branch); 9 attack runs, 4 `qb template prep` runs and 1 mirror run, all on the final tree | `proof-for-publish/QubesOS__qubes-builder-gentoo__15-detached-signature/` (README, 21 logs, 15 scripts and image layers) | `JUDGE-QUEUE/items/RESUBMIT-V3-builder-gentoo-PR-15.json`, kind `pr-revision`, with body, title and reply |

## What the revision does

`prepare-chroot-base` verified the signature of the clearsigned stage3 `.DIGESTS` and then took SHA512 lines from the whole file. So an attacker on the plain-HTTP download path could append a hash line for their own tarball, and the build extracted it as root (QubesOS/qubes-issues#11386). The new commit downloads Gentoo's detached `<stage3>.asc` and runs `gpg --verify` on it and the tarball, the way the script already checks the Portage snapshot. It passes both files with their full path and removes the hash parsing and the `pushd`/`popd` around it.

Why rewrite (PR-15/DECISION.md):
- attribution.json gives the old patch to Gemini 4 Neon and Gemini 4 Carbon, so no line of it is kept.
- The old commit did four things: HTTPS, `gpg --decrypt` parsing, refusing `GENTOO_MIRROR` without a key, and the Portage regex.
- Both options we offered DemiMarie on 14 Dec drop the `.DIGESTS` parsing. The gpg option needs nothing outside this repository.

## Verification (proof README)

| Run | Tree | Result |
|---|---|---|
| B1 forged `.DIGESTS` | `main` | dummy tarball extracted |
| B2 no `.asc` / B3 forged `.DIGESTS` as `.asc` / B4 Gentoo's real `.asc` | fix | refused (wget exit 8 / `not a detached signature` / `BAD signature`), nothing extracted |
| B5 forged `.DIGESTS` | fix reverted | dummy tarball extracted |
| B6, B7 stage3 named `-h`, `--help` in the unverified list | fix | `BAD signature`, nothing extracted |
| `qb -t gentoo-minimal template prep`, root GnuPG home exists | `main`, fix | real stage3 verified and extracted, then both stop at the Portage snapshot download (separate bug) |
| mirror `GENTOO_DISTFILES=https://gentoo.osuosl.org` | fix | real stage3 verified and extracted |
| new executor container (A1, A2, two qb runs) | `main`, fix | `No public key`, nothing extracted (separate fail-closed bug) |

Environment:
- qubes-builderv2 `12fc331`, podman executor.
- Image from its `dockerfiles/fedora.Dockerfile` (Fedora 42, GnuPG 2.4.9), minus the Arch devtools clone, which gitlab.archlinux.org refused with HTTP 403.
- Two test-only layers: sudo without the PAM account check, and root's GnuPG home created before the build.
- Host aws2, podman 4.9.3, KSM on; nothing depends on timing or memory.

Not tested: the Qubes executor (disposable), and a full template build, which stops on `main` too.

Supporting checks on the proof page:
- No R4.3 template repository lists a Gentoo template.
- distfiles.gentoo.org and three mirrors serve the `.asc`.
- Ubuntu 24.04's gpg (2.4.4) doesn't default to keyboxd.
- The served stage3 list has no SHA512 section of its own.

## Council record (lab host `COUNCIL/`)

| Round | Kind | Tree or text | Critic (actual model) | Result | Outcome |
|---|---|---|---|---|---|
| `...-PR-15/round-1` | plan | PLAN.md | GPT 6.3 Astra | blocking, 3 points | entry point found (builderv2 template prep); no run with modified code counts; two fold tiers; HTTPS dropped to a tracker note |
| `...-PR-15/round-2` | patch | `3d495b3` | GPT 6.3 Astra | clean | commit message reworded |
| `...-PR-15-shape/round-1` | shape | `3d495b3` | Gemini 4 Neon (GPT returned empty, not counted) | shrink, 1 point | dash-name bypass reproduced (gpg printed its help and exited 0, dummy extracted); fixed with full paths, `pushd`/`popd` removed; whole proof re-run |
| `...-PR-15-shape/round-2` | shape | `b6937a1` | GPT 6.3 Astra | ship | tree recorded in `round-2/TREE`; the last review of the code |
| `...-PR-15-reply/round-1` | reply (cut-only) | reply-r1.txt | GPT 6.3 Astra | clean | cut text taken as `reply.txt` |
| `...-PR-15-prose/round-1` | prose (cut-only) | body-r1.md, title.txt | GPT 6.3 Astra | clean | cut text taken as `body.md`, with 2 restored security-grounds facts and 1 skimmed sentence deleted; title uncut |

Every round has SUMMARY.md and RESPONSES.md. Size by round, against `main`:

| Point | Diff |
|---|---|
| old head | +13/-5, 2 files |
| after patch round 2 | +2/-6 |
| after shape round 1 | +2/-8; the two extra deleted lines are `pushd`/`popd`, no line added |

## Style check (each WARN answered)

- `body.md` (`--kind pr-body`, with the title): 0 failures, 2 warnings.
  - W12: "root's GnuPG home" and "Ubuntu's" in one sentence. Kept: both are plain possessives, and rewording isn't a cut or a restoration.
  - W11: `GENTOO_DISTFILES`, `.asc`, `.DIGESTS` in the mirror sentence. Kept: they are the names a mirror operator needs.
  - 275 visible words (information only).
- `reply.txt` (`--kind reply`): 0 failures, 1 warning. W11: `sqv`, `keys/`, `sequoia-sqv`. Kept: they are what a switch would touch, and a cut would remove the reason `sqv` was left out.
- Commit message (`--kind commit-msg`): 0 failures, 0 warnings. Branch (`--kind shape`): 0 failures, 0 warnings.
- Proof README and the four tracker notes (`--kind issue`): 0 failures, 0 warnings.

## Models per step (from this lane's transcript and the council records)

| Step | Model |
|---|---|
| Finding | unknown (attribution.json, DEEP-ATTRIB: 9-12 Dec audit passes) |
| Verification | Claude Opus 5.5 (L8, 12 Dec, per attribution.json); Claude Opus 5.5 (this lane, all runs of 16 Dec) |
| Code (patch and commit message) | Claude Opus 5.5 (this lane; out.jsonl and the session file hold only `anthropic/claude-opus-5-5` messages, no fallback) |
| Plan, DECISION, FACTS, proof page, tracker notes, RESPONSES, this file | Claude Opus 5.5 |
| Body and reply text | Claude Fable 5.1 (prose_writer.py, clean context; body draft 3 of 3), cut by GPT 6.3 Astra; two restorations, one deletion and both disclosure sentences by Claude Opus 5.5 |
| Reviews | GPT 6.3 Astra (plan, patch, shape round 2, prose, reply); Gemini 4 Neon (shape round 1). Before posting in 2026: unknown (attribution.json) |
| Kind judgement | SEC-KIND-SWEEP (GPT 6.3 Astra, Gemini 4 Neon fallback): sec:mid. SEC-KIND-XFAM (Claude Opus 5.5): sec:low. This lane (Claude Opus 5.5) kept sec:low after the narrower precondition |

## Tracker notes (not submitted; `PR-15/tracker-notes/`)

| Note | What it is |
|---|---|
| `https-distfiles.md` | Plain-HTTP default for distfiles.gentoo.org (hardening, with the patch) |
| `gentoo-mirror-without-key.md` | Unkeyed `GENTOO_MIRROR` is the maintainer's choice (`b127cae`, `1527497`); the refusal was dropped |
| `portage-snapshot-listing.md` | Every build stops at the Portage snapshot download (the listing gained `title` attributes), with the one-line fix |
| `gpg-keyboxd-fresh-home.md` | In a new builderv2 Fedora executor container the stage3 check fails for every stage3 (gpg 2.4 keyboxd ignores `--keyring`); fails closed |

## For the judge and the orchestrator

- Publish the proof folder first, then put the README permalink in place of `PROOF_URL` in `body.md`. The page has no model list: the pipeline adds it from `models`. All 37 file names pass the tracker's `git check-ignore`.
- The queued issue edit `RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11386` still describes the old head ("downloads over HTTPS and reads hashes only from verified signed output. At 5c2610a, ..."). After this push its Fix clause is wrong. Hold or update it when this item is applied.
- `reply.txt` answers DemiMarie's Sequoia question by saying which option the revision took. She isn't this repository's maintainer, and nobody asked for this exact change. The plan council recommended one factual update, so the item carries it with a note; post it only if you agree. It uses the parenthesised disclosure, which `style-check --kind reply` requires; the colon form fails there.

## Duplicate check

- `docs/submissions.md` lists this PR and QubesOS/qubes-issues#11386, nothing else for this repository.
- The judge queue holds, for this PR, the done `REPLY-GENTOO-15`, the done `SEC-KIND-XFAM` retitle and the held `SEC-KIND-SWEEP` retitle (resolved). No other revision item exists.
- The PR thread (snapshot 04:07:35Z) has the same two comments and no review.

## Deviations and weak points

- The repository has no guide under the code skill. I read `families/build-ci.md` and `repos/qubes-builder-archlinux.md` instead.
- prose_writer examples: this repository has only two non-empty merged bodies (fepitre's #9 and #7). The third example is marmarek's qubes-builder-archlinux#74.
- The body took three writer runs:
  - draft 1 lacked the precondition;
  - draft 2 failed the security-grounds check (no attacker word) and named code in its lead.
  - The task lines are kept as `writer-task-body*.txt`.
- The testing fold has eight short sentences, against three to five in the brief. The cut round split the writer's five.
- The end-to-end runs use two test-only image layers and leave out the Arch devtools step (see Verification). The Qubes executor and a full template build are untested.

## Lab hygiene

No VM, qube or nested lab was used. All containers ran with `--rm`. Loop devices that `prepare-image` left after failed runs were detached; none remain. The three images this lane built were removed. Scratch stays under `/srv/lanes/RESUBMIT-V3-builder-gentoo/tmp/` on aws2: git worktrees, a venv and the qubes-builderv2 checkout.

## Files (lab host, `RESUBMIT-V3-builder-gentoo/`)

| File | Contents |
|---|---|
| `NOTES.md` | skills and guide lines, owner and duplication counts, triage, harness mistakes |
| `PR-15/DECISION.md`, `PLAN.md`, `FACTS.md`, `REPLY-FACTS.md`, `VERIFY-SUMMARY.md` | the decision, the plan, the fact sheets and the verification record |
| `PR-15/body.md`, `title.txt`, `reply.txt`, `push.md` | what the judge posts and how |
| `PR-15/pr15-fix-gentoo-digests-gpg-decrypt.bundle` | the final branch |
| `PR-15/queue-item.json`, `0001-*.patch`, `final.diff`, `commit-msg.txt` | the queued item and the code |
| `PR-15/body-writer-1.md`, `-2.md`, `body-writer.md`, `writer-task-body*.txt` | the writer's drafts and task lines |
| `PR-15/style-check-*.txt`, `context-*.md` | checker outputs and council contexts |
| `PR-15/tracker-notes/` | the four tracker notes |
| `proof-for-publish/QubesOS__qubes-builder-gentoo__15-detached-signature/` | the proof folder |
