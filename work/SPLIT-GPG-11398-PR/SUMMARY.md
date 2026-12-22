# SPLIT-GPG-11398-PR: fix PR for QubesOS/qubes-issues#11398 (QubesOS/qubes-app-linux-split-gpg)

Result: queued, as `JUDGE-QUEUE/items/SPLIT-GPG-11398-PR.json` (kind `new-pr`, title `Disallow --trusted-key [sec:low]`).
It is option B, as the orchestrator decided on 17 Dec: one line out of the option allow-list in `src/gpg-common.h` and its
test in its own commit, with `qubes-gpg-client-wrapper` unchanged. Branch `fix/disallow-trusted-key`: fix 79ceb84, test
597406a, tree `2919a1896baed2c8636239e1e5f5332fb5069e8c`, base upstream main 7cf7339 (2.0.89, still upstream main at
16:30Z). Shape round 5 (GPT 6.3 Astra) says ship for this exact tree. The live proof on bare-metal Qubes OS 4.3.2 is
done, and the proof folder is ready for publishing: `proof-for-publish/QubesOS__qubes-app-linux-split-gpg__disallow-trusted-key/`.
New PRs are held at the queue since 15 Dec; this item waits there like the others.

## For the orchestrator and the judge

- One change from the resume note's wording. It asked the PR to say that keys left ultimately trusted by earlier
  requests stay trusted until reset, "noting this persistence is from #11398 and not re-tested after the fix". This run
  tested it on the fix build (`logs/20-sops.log` steps 3 and 4): with the backend keyring that main's sops run had
  left at validity `u`, ownertrust `u`, client B still got `TRUST_ULTIMATE` after the update, and the reset from the
  issue (`echo <fpr>:2: | gpg --import-ownertrust`, "changing ownertrust from 6 to 2") brought it back to
  `TRUST_UNDEFINED`. So the PR states the tested fact instead of calling it untested.
- The PR text says what the resume note asked: the security grounds first, that sops encryption through the wrapper
  fails with "Forbidden option: --trusted-key" once either side runs the update while decryption keeps working (shown,
  including a file encrypted before the update), that earlier trust stays until reset, and it ends the visible text
  with the direct question: `--always-trust` in place of `--trusted-key` when encrypting (option A, with its
  multi-recipient cost) or only for a request that encrypts to exactly the named key (option C).
- Shared lab (perf3bm, 17 Dec): the LOCK was held by a leaked `qrexec-policy-agent` that EXP-U50-01-FIX started from
  its locked shell (fd 8 LOCK, fd 9 LOCK.display), twice. I logged NOTEs in SWAP.log (15:47:44Z, 15:59:31Z). A first
  pass ran without the lock (it swaps no dom0 package and adds only its own qubes and policy files), then every
  published run was repeated under the lock (16:09:31Z to 16:25:45Z, START and END lines in SWAP.log). RESUBMIT-V3-
  core-admin-1029 freed the lock both times by restarting that agent without the descriptors and queued behind me. A
  memory note records the leak and the `flock -o` way to avoid it.
- council.py reads grants only from `/srv/lanes/council/<item>/` on aws2, and GRANT-ROUND-5 was on the lab host only,
  so I copied the orchestrator's file there unchanged (15:39Z).

## What was done

| Step | Result | Where |
|---|---|---|
| Duplicate search, 17 Dec 15:24Z and again at queue time | none: no split-gpg PR about `--trusted-key` (newest PR #124, closed; none open), #11398 has no linked PR (live timeline: DemiMarie's comment of 14 Dec, our tracker commit 4c0ba0b, our title edit), nothing in submissions.md or the queue | `NOTES.md` |
| Branch for option B | rebuilt from main: fix 79ceb84 (one line), test 597406a (test_090, helper `backend_trust()`, the import inline as test_032 does), reverted arm 6469198; option A kept on `option-a/*` branches, its patches, bundle and proof under `patch/option-a`, `out/option-a`, `archive/proof-option-a` | checkout, `patch/`, `out/` |
| Bundle | `out/qubes-app-linux-split-gpg-disallow-trusted-key.bundle` (sha256 10830ca4...), head 597406a on `refs/heads/fix/disallow-trusted-key`, needs 7cf7339; checked against a fresh fetch of upstream main: author and committer faycalbaklouti, unsigned, no co-author lines, tree 2919a189 | `out/` |
| Build checks | `make -C src` with `-Werror`, `bash -n`, `py_compile` on 7cf7339, 79ceb84 and 597406a: all exit 0; black 26.12 `-l80`: no new differences | proof `logs/00-build-checks.log` |
| Builds | RPMs from `rpm_spec/gpg-split.spec.in` in a Fedora 44 container: main (stock, reused), the fix, the fix reverted; all three ship main's wrapper (sha256 c6fb055e...) | proof `build/` |
| End-to-end arms (locked pass) | main and revert: client A's `--trusted-key` makes client B go `TRUST_UNDEFINED` to `TRUST_ULTIMATE`, backend validity/ownertrust `-`/`-` to `u`/`u`; fix: "Forbidden option: --trusted-key" from the fixed client and from main's client binary, client B stays `TRUST_UNDEFINED` | proof `logs/10-*`, `11-*`, `12-*` |
| Normal use | clearsign, detached sign and verify, encrypt and decrypt, encryption to an untrusted key (refused, works with `--always-trust`), `git commit -S` and `git verify-commit`: the same on all three builds | same logs |
| sops across the update | main: encryption works and leaves the recipient ultimately trusted; fix: the old file decrypts, encryption fails with "Forbidden option"; old trust stays until the reset; fixed backend with old clients and old backend with fixed clients: encryption fails the same way | proof `logs/20-sops.log` |
| Repository tests (adapter, qubesd untouched) | test_090: main FAIL, fix ok, revert FAIL ("Tuples differ: ('u', 'u') != ('-', '-')"); whole `TC_00_Direct` class with the fix: Ran 15 tests in 563.609s, OK; 0 dom0 clock changes, no qubesd restart | proof `logs/integ-*.log` |
| Shape round 5 | GPT 6.3 Astra: ship, 0 blocking, on tree 2919a189 | `COUNCIL/SPLIT-GPG-11398-PR/round-5/` |
| PR text | written by `prose_writer.py` (claude-opus-5-5, clean context), then four style edits and one restored fact by me before round 1 | `texts/`, `planned/` |
| Prose round 1 (body and title) | GPT 6.3 Astra: clean; 12 cuts on the body, 9 taken as they are, 3 required facts restored (the boundary "other qubes", "I reproduced this ... with `--trusted-key`", and "sops" before "encryption", without which the text claimed a wider break); title 0 cuts; reader 0 gaps | `COUNCIL/SPLIT-GPG-11398-PR-body/round-1/` |
| Prose round 2 (body) | GPT 6.3 Astra: clean; 8 cuts, all taken; reader 0 gaps; the final body is this round's cut text byte for byte | `COUNCIL/SPLIT-GPG-11398-PR-body/round-2/`, `planned/pr-body.md` |
| Proof folder | README by Claude Opus 5.5, style-check `--kind issue` 0 failures, 1 warning (answered below); `git check-ignore`: 0 of 36 paths ignored; no host names, IP addresses or lane paths | `proof-for-publish/QubesOS__qubes-app-linux-split-gpg__disallow-trusted-key/` |
| Queue item | `JUDGE-QUEUE/items/SPLIT-GPG-11398-PR.json`, with `proof_author_lane` SG-S16-split-gpg-11398 | queue |

## Council record

| Item and round | Kind | Critic (actual model) | Result | Answers |
|---|---|---|---|---|
| SPLIT-GPG-11398-PR 1 | plan | GPT 6.3 Astra | blocking (4), answered | `COUNCIL/SPLIT-GPG-11398-PR/round-1/RESPONSES.md` |
| SPLIT-GPG-11398-PR 2 | patch | GPT 6.3 Astra | blocking (4), answered | `round-2/RESPONSES.md` |
| SPLIT-GPG-11398-PR 3 | shape, tree dc7edf09 (option A) | GPT 6.3 Astra | shrink, held | `round-3/RESPONSES.md` |
| SPLIT-GPG-11398-PR 4 | shape, same tree (granted) | GPT 6.3 Astra | shrink, held | `round-4/RESPONSES.md` |
| SPLIT-GPG-11398-PR 5 | shape, tree 2919a189 (option B, granted) | GPT 6.3 Astra | clean, ship | `round-5/RESPONSES.md`, `round-5/TREE.txt` |
| SPLIT-GPG-11398-PR-body 1 | prose (cut and reader), body and title | GPT 6.3 Astra | clean | `COUNCIL/SPLIT-GPG-11398-PR-body/round-1/RESPONSES.md` |
| SPLIT-GPG-11398-PR-body 2 | prose (cut and reader), body | GPT 6.3 Astra | clean, final text | `round-2/RESPONSES.md` |

## Models used for each step

From the transcripts: the three sessions of this lane have 258, 42 and 178 assistant messages, all `claude-opus-5-5`,
with no refusal fallback (one provider error in the first session, which no other model answered). The council critic
was `gpt-6.3-astra` (actual model) in all seven rounds.

| Step | Model |
|---|---|
| finding and first verification of the issue (earlier lanes) | on the proof page of the issue: finder not recorded, verification Gemini 4 Carbon |
| duplicate searches, plan, council answers, lane notes | Claude Opus 5.5 |
| fix, test, commit messages (option B) | Claude Opus 5.5 |
| builds, test scripts, adapter, end-to-end runs, repository tests | Claude Opus 5.5 |
| PR text | Claude Opus 5.5 through `prose_writer.py` (clean context, `model=claude-opus-5-5`), then my five pre-round edits and three restorations (Claude Opus 5.5) |
| proof README, SUMMARY.md | Claude Opus 5.5 |
| review of the plan, the patch, the final tree (shape rounds 3 to 5) and the PR text (prose rounds 1 and 2) | GPT 6.3 Astra |

## style-check

- `--kind commit-msg`: fix 0 failures, 2 warnings (S11 `dash_semicolon`: the `--` of `--trusted-key`, an option name that
  has to stay as spelled); test 0 failures, 0 warnings.
- `--kind shape --git <checkout> --base origin/main`: 0 failures, 0 warnings, tree 2919a189, 1 changed non-test line,
  33 test code lines.
- `--kind pr-body` on the final body with the title: 0 failures, 0 warnings (315 visible words; this repository's merged PRs have a median of 22, so the text is long for it, because it carries the sops consequence, the old-trust note and the question the orchestrator asked for).
- `--kind issue` on the proof README: 0 failures, 1 warning. WARN models-line ("the per-step model list belongs on
  the proof page, not in the body"): this README is the proof page, and the per-step list is the user's rule for it.

## C8 (code final check), rows before queueing

1 guide read before the first edit: yes (15:22Z). 2 allowed to send: demonstrated security issue, issue open, no
duplicate, no unanswered review. 3 reproduced on main 7cf7339: yes (locked pass). 4 owner note: `gpg_allowed_options[]`,
enforced by `parse_options()` in client and server; the diff changes only that table. 5 duplication counts: NOTES.md,
`backend_trust()` 0 on base, 2 calls on head, one helper. 6 review findings triaged: RESPONSES.md of rounds 1 to 5.
7 size: 1 changed non-test line. 8 lint and tests: as above, packaging files unchanged (no new file). 9 three arms in
the repository fixtures: yes. 10 built as shipped and run, must-keep-working list passed (sign, verify, encrypt,
decrypt, git signing, `test_080_option_parser`; sops encryption is the one stated change): yes. 11 commit messages
clean, no co-author trailer: yes. 12 shape review says ship for this tree: yes (round 5). 13 signature: the judge's.
14, 15: n/a. 16 text: style-check 0 failures, council rounds above.

## Clean-up

- perf3bm: the three templates, the three test qubes, the test qubes of the repository tests and both policy files
  removed (0 left); `rpm -V qubes-gpg-split-dom0` clean and the dom0 package list unchanged; qubesd not restarted;
  LOCK released at 16:25:45Z (SWAP.log END line). Kept: `/root/e2e/SG11398B` logs and scripts (348 KB); the RPMs and
  the sops binary were deleted there. perf2bm was not used this session.
- aws2: podman image `sg11398-f44-build` and scratch under the lane's scratch folder.


## Resume check, 2026-12-21 18:2xZ (Claude Opus 5.5)

The lane was restarted after the item was already handled. Nothing was redone. Checked directly:
- `JUDGE-QUEUE/done/SPLIT-GPG-11398-PR.md`: posted by post_apply.py at 2026-12-17T22:21:02Z as
  https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/125 (head 07ce5031, tree 2919a189, the tree shape round 5 passed).
- #125 has no comments or reviews (snapshot of 2026-12-21T15:07Z and the anonymous API both show 0). #11398's timeline shows nothing new since the cross-reference from #125.
- Upstream main is still 7cf7339, the PR's base.
- perf3bm and perf2bm: no qubes of this lane left, and no LOCK held by it.
Nothing is owed to a maintainer now. The next step for this item is any review that comes in on #125, which the watcher reports.
