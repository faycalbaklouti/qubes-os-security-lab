# securedrop-workstation#2071: fix and tests in separate commits

The branch of [freedomofpress/securedrop-workstation#2071](https://github.com/freedomofpress/securedrop-workstation/pull/2071) now has two commits instead of one. The fix comes first and its tests second. The files are the same as before, so the live run of 15 Dec still applies to this branch.

## Commits

| Commit | Subject | Tree |
|---|---|---|
| `e91eca8ef337` | Accept USB paths with spaces in submission key export | `3ea887ef8490` |
| `ad9a2c550d84` | Add tests for the USB export folder checks | `a5cf1f564d0a` |

Both sit on `main` at `b7f8edbd553f`, the base of the PR. The earlier head was one commit, `73e75e307195`. It has the same tree as the new head, `a5cf1f564d0ad6edf29944f74209f4f3981983dc`. [`commits.txt`](commits.txt) and [`trees.txt`](trees.txt) hold the output of these commands:

```
git log --format='%H %T %s' b7f8edbd..HEAD
git rev-parse HEAD^{tree} 73e75e307195e068467e71f466964c908e0cb00d^{tree}
```

The new tests come after the fix because they fail without it. The live proof shows that failure in its unit-test table.

## Each commit on its own

I ran the lint and local test targets of the Makefile on a checkout of each commit. They ran in a Fedora 41 container with poetry 2.1.1 and Python 3.13, as in CI.

| Commit | `make lint` | `make test-local` |
|---|---|---|
| `e91eca8ef337` (fix) | exit 0 | 290 passed, 238 skipped |
| `ad9a2c550d84` (tests) | exit 0 | 293 passed, 238 skipped |

The fix commit adds no tests, so its count matches `main`. The tests commit adds the three new cases, and all of them pass. The logs are in [`unit-tests/`](unit-tests/).

## Live run

The end-to-end run on bare-metal Qubes OS 4.3.2 is on [the proof page of 15 Dec](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/freedomofpress__securedrop-workstation__2071-revision/README.md). That page compares `main` with this tree. It has the full logs, terminal recordings, scripts and full-screen captures. That run installed a `securedrop-submission-key` with sha256 `1879d27e5bca...`. The script in this branch has the same hash.

Written with AI assistance: Claude Opus 5.5 split the commits, ran the checks of each commit in the container and wrote this page; the tree hashes and test counts above come from the logs in this folder.

<!-- models: freedomofpress/securedrop-workstation#2071 -->
## Models used for each step of freedomofpress/securedrop-workstation#2071

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB: no lane or judge-queue record ties the finding to a session) |
| verification | Claude Opus 5.5 (12 Dec live proof, lane L8-e2e-build-boot; 15 Dec bare-metal run and three-arm unit tests, lane REV-2071-DEEPLOW; 16 Dec per-commit make lint and make test-local, this lane) |
| code | Claude Opus 5.5 (original patch: session 'Opus adversarial verify p6b Qubes+SDW'; revision, tests and fix commit message: lane REV-2071-DEEPLOW, transcript /srv/lanes/REV-2071-DEEPLOW/out.jsonl, all assistant messages Claude Opus 5.5; the strict ASCII decode and the two errors follow deeplow's review sketch; commit split and tests commit message: this lane, Claude Opus 5.5) |
| review | original head: Claude Fable 5.2 (C1-review-fable), Gemini 4 Carbon (C2-review-carbon), 15 Dec revision: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (REV-2071-DEEPLOW council rounds 1-4), this rework: GPT 6.3 Astra (plan round 1, shape round 2 ship on tree a5cf1f56, prose round 1 cuts and reader) |
| text | this rework: drafted by Claude Opus 5.5 (prose_writer.py), pre-council fixes by Claude Opus 5.5, cuts by GPT 6.3 Astra; earlier bodies: Gemini 4 Neon (first body), Gemini 4 Carbon (12 Dec edit, lane L8), Claude Opus 5.5 (15 Dec revision) |
| kind judgement | unknown for the original tag; kept bug:low by this lane (Claude Opus 5.5): no attacker crosses a boundary, the wrong folder is inside the user's own vault and holds only the public key |
<!-- /models: freedomofpress/securedrop-workstation#2071 -->
