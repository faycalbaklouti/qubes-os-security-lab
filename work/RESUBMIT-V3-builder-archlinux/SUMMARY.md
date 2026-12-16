# RESUBMIT-V3-builder-archlinux: summary

| PR | keep or rewrite | commits | diff against base (before → after) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-builder-archlinux#83](https://github.com/QubesOS/qubes-builder-archlinux/pull/83) `[sec:high]` | rewrite (shrink) | 1 → 1: `620536335c` becomes `dcc84e55`, tree `bccb8e26`, unsigned, no trailers; the repository keeps no tests, so there is no test commit | 5 files +89/-6 → 3 files +16/-3 | `./qb template prep build` of the final tree; builds of stock, fix, reverted and fix-on-a-stock-cache; keyring comparison including expiry; stock and final RPMs installed and booted on Qubes OS 4.3.2 | `proof-for-publish/QubesOS__qubes-builder-archlinux__83/` | `JUDGE-QUEUE/items/RESUBMIT-V3-builder-archlinux-PR-83.json` (pr-revision) |

## What changed and why

The live head was a correct fix wrapped in extra code: 62 lines of scrubbing and fail-closed checks in 09_cleanup.sh, mode changes, a guard for an argument, and a second `chattr -i` in 00_prepare.sh. The rewrite keeps only the fix and what it needs (DECISION.md):

1. arch-chroot-lite passes the chroot path to `setup_volatile_secret_key_dir` again (the regression from f077e5e).
2. prepare-chroot-base populates the new root's keyring right after pacstrap. Without this, the image keeps the bootstrap tarball's older keyring: in the first candidate, three Arch packager keys expired on 2026-12-31. The plan critic found this gap and the first-candidate build confirmed it.
3. 04_install_qubes.sh creates the secret key in the same call that adds and signs the Qubes repository key.
4. prepare-chroot-base's exit trap clears the immutable flag on the bootstrap's key directory, so the cache can still be removed.

The title follows the new commit subject: `arch-chroot-lite: keep the pacman secret key out of the image [sec:high]` (title.txt). No reply is owed: the PR has no comments or reviews.

## Results

| Image or template | Secret key files on disk | Keyring other than local master keys |
|---|---|---|
| stock build and booted stock template | 1 (3787 bytes) | - |
| reverted build (tree = base tree, built on its own) | 1 | identical to stock |
| fix build, and fix on a cache with a stock bootstrap | 0 | identical |
| final tree via `./qb`, and the booted final template | 0, immutable directory with README only | identical (182 keys, validity, expiry, owner trust) |

In the booted final template, pacman with `LocalFileSigLevel = Required` installed a signed Arch package, reinstalled a signed Qubes package, and refused a package signed by an unknown key. Not tested: builder v1, and mirror downloads inside the booted template (the test system has no template network; those ran in a chroot of each image).

## Councils (one critic per round, GPT 6.3 Astra; author Claude Opus 5.5)

- Code: `COUNCIL/RESUBMIT-V3-builder-archlinux-PR-83-plan/`. Round 1 plan: blocking, 3 points (populate, cache reuse, evidence). Round 2 patch: blocking, 2 points (boot test and `./qb`, expiry). Round 3 patch: clean. Answers are in RESPONSES-*.md.
- Shape: `COUNCIL/RESUBMIT-V3-builder-archlinux-PR-83-shape/round-1`: ship, 0 points, tree `bccb8e2642bdf66e9332abb8ef1d9d88a01dfeeb` (round-1/TREE).
- Prose: `COUNCIL/RESUBMIT-V3-builder-archlinux-PR-83/round-1`: clean, 17 cuts, and the reader restated the lead. A first start of this round was stopped before any critic answered, so I could fix two style-check FAILs first; its partial folder on aws2 is `round-1-aborted`.
- Separate item IDs per phase keep each phase within the 3-round cap. The plan item carries the patch rounds as rounds 2 and 3.

## Model record (from transcripts)

| Step | Model |
|---|---|
| Finding (9 Dec) | an AI audit lane (E4); its findings were reviewed by Claude Fable 5.2 and Gemini 4 Carbon (tracker advisory 53) |
| Decision, plan, patch, commit message | Claude Opus 5.5 (this session: all assistant messages are `claude-opus-5-5`, with no fallback) |
| Builds, `./qb` run, keyring dumps, boot tests, proof page, FACTS.md | Claude Opus 5.5 |
| Plan, patch and shape reviews | GPT 6.3 Astra (each critic's transcript shows only `gpt-6.3-astra`) |
| PR body | Claude Opus 5.5, clean context via prose_writer.py. The tool timed out because omo didn't exit after the writer had finished. The text is the writer session's final message (body-writer.source.txt). |
| Prose cut and reader | GPT 6.3 Astra |
| Edits I made to the body | one factual correction (clones carry the same key instead of being compromised through the template), four mechanical fixes for style-check FAILs and WARNs before the cut round, the disclosure sentence, and one restored fact after the cut ("shown in"). Each is listed in RESPONSES-prose-r1.md. |

## Checks and warnings

- style-check, commit message: 0 failures, 0 warnings.
- style-check, shape (`--kind shape --git repo --base main`): 0 failures, 0 warnings, 19 changed non-test lines. Above-30 reason: n/a.
- style-check, PR body (`--kind pr-body`, with the title): 0 failures, 1 warning. The W12 possessive in "the build host's key directory instead of the chroot's" is the cut round's own wording. I kept it because I may only restore facts after that round, and the pair reads clearly.
- style-check, proof README (`--kind issue`): 0 failures, 11 warnings. `models-line`: this file is the proof page, where the per-step model list belongs, so the warning doesn't apply. The W11 identifier warnings come from the command and file names a proof page has to list. The S6/S11 warnings fall on the one-line `Models used:` list, whose steps are separated by semicolons because the checker allows model names only on that line.
- shellcheck on the three touched files: base 7 findings → head 5. SC2120/SC2119, the bug itself, are gone, and nothing new was added.

## Duplicate check

This revises our own open PR. Nothing in submissions.md, JUDGE-QUEUE or GitHub (an open-PR search of the repository) duplicates it. The companion PR QubesOS/qubes-core-agent-linux#712 handles installed templates and is not touched here.

## Follow-ups (tracker notes, not this PR)

- The fstab ramfs line in 04_install_qubes.sh uses `mode=600` while arch-chroot-lite uses `mode=000`. Cosmetic: root bypasses both.
- Revocation certificates for the local master keys ship in openpgp-revocs.d. They can only revoke, not sign.
- archlinux-keyring's populate still fails at runtime in every template (QubesOS/qubes-issues#11196).
- `prose_writer.py` should catch `subprocess.TimeoutExpired` or read the session's final message when omo doesn't exit.

## Hosts and cleanup

Builds ran on e2e1 after capacity checks; all pr83 containers, images, RPMs and caches were removed (1.6 MB of logs left in its run folder). Boot tests ran on e2e1-lab3-dom0 under /root/e2e/LOCK, with SWAP.log entries including one correction. Both test templates were removed (0 qubes, 0 volumes left), along with /root/pr83 and the /var/tmp logs. Staging files on e2e1-lab2-dom0 and dom0 were removed unused, and partial speed-test files on perf2bm and perf3bm were deleted.
