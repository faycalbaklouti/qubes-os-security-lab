# SPLIT-GPG-11398-PR: fix PR for QubesOS/qubes-issues#11398 (QubesOS/qubes-app-linux-split-gpg)

Result: the patch, its tests, the builds and the end-to-end proof are done. The council's last allowed round
(round 3, shape, GPT 6.3 Astra) said "shrink", so the item is held for the orchestrator. No PR text and no
queue item were written: the description skill (D1.1) writes the text only after the shape review says ship, and
judges post only with a clean last round.

## The decision the orchestrator has to make

Both designs fix the security issue the same way: `--trusted-key` leaves `gpg_allowed_options[]`, so the client
and the backend refuse it ("Forbidden option: --trusted-key"). They differ only for sops users.

| | A: the reviewed tree (recommended) | B: the shape critic's shrink |
|---|---|---|
| change | allow-list line, plus `gpg-client-wrapper` sends `--always-trust` for `--trusted-key` when the request encrypts and refuses it otherwise | allow-list line only |
| sops through the wrapper | works, no trust left behind (shown live) | encryption fails, "Forbidden option: --trusted-key" (shown live with an old wrapper against the fixed backend) |
| caller with `--trusted-key A` and recipients A and B | B's validity isn't checked either; nothing stored; no such caller known | refused |
| non-test lines | 35 | 1 |

Evidence for A: d1b3dff (2020) allowed the option only for sops; sops passes one `-r <fingerprint>` per call with
`--trusted-key <last 16 hex digits>` (seen through a logging shim in the live runs); `--always-trust` is already
allowed for clients, so the mapping grants nothing new; 3c52800 "Disallow --command-fd" (the QSB-084 release)
refused an option in C and kept its tool (reprepro) working in the wrapper. Evidence for B: smallest change; the
repository guide's "change outside the allow-list design"; marmarek on #61 objected to the wrapper changing what
gpg does relative to the request; marmarek on #79 called split-gpg v1 "not worth investing too much time".
I recommend A with the multi-recipient limit stated in the PR and a direct question to the maintainer whether to
drop the wrapper part (AGENTS.md 7e). Details: `COUNCIL/SPLIT-GPG-11398-PR/round-3/RESPONSES.md`.

To go on, either way: write `GRANT-ROUND-4` in `COUNCIL/SPLIT-GPG-11398-PR/` and run one more shape round on the
final tree. With A, then the PR text (`prose_writer.py` from `texts/facts.md`, item `SPLIT-GPG-11398-PR-body`), its
prose rounds, publishing the proof folder, and the queue item. With B: drop the wrapper hunks from the fix commit
and `test_091` from the test commit, rewrite both messages, build B, and run one live sops round trip through the
wrapper (the backend results of A carry over: same `src/` change); then the same steps as for A.

## What was done

| Step | Result | Where |
|---|---|---|
| Duplicate search | none: no split-gpg PR about `--trusted-key` (search of 124 PRs), #11398 has no linked PR, nothing in submissions.md or the queue | `NOTES.md` |
| Plan | options A to D, maintainers' evidence, decision | `PLAN.md` |
| Patch | `a325bb7` Disallow --trusted-key (fix), `591be64` tests: add tests for --trusted-key; author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned, no Co-authored-by; tree `dc7edf09085887e75792ad200c5e80270d8785ce`; base main `7cf7339` (2.0.89) | `patch/`, `out/qubes-app-linux-split-gpg-disallow-trusted-key.bundle` (sha256 `0aa837aed7d050d8...`, head 591be64 on `refs/heads/fix/disallow-trusted-key`, needs 7cf7339) |
| Build checks | `make -C src` with `-Werror`, `bash -n`, `py_compile` pass on main and on the branch; black at 80 columns: no new differences | proof `logs/00-build-checks.log` |
| Builds | RPMs from `rpm_spec/gpg-split.spec.in` in a Fedora 44 container: main, the branch, the fix reverted (`37c88cc`) | proof `build/` |
| End-to-end, three arms (bare-metal Qubes OS 4.3.2) | main and reverted: client A's `--trusted-key` makes client B's check go `TRUST_UNDEFINED` to `TRUST_ULTIMATE`; the branch: refused, also with main's client binary (backend check), B stays `TRUST_UNDEFINED` | proof `logs/10-*`, `11-*`, `12-*` |
| Normal use | clearsign, detached sign, encrypt/decrypt, `git commit -S`/`verify-commit`, sops 3.13.3 round trip: all work on all builds; after sops the recipient stays `TRUST_UNDEFINED` only with the branch | same logs |
| Mixed versions | fixed backend + old client: sops encryption fails "Forbidden option"; old backend + new client: works | proof `logs/20-mixed.log` |
| Repository tests (adapter, second bare-metal host, 0 clock changes) | new tests: main FAIL, branch ok, reverted FAIL; whole `TC_00_Direct` class with the branch: Ran 16 tests in 972.586s, OK (`test_080_option_parser` included) | proof `logs/integ2-*.log` |
| Proof folder | README written by Claude Opus 5.5; style-check `--kind issue` 0 failures, 0 warnings; `git check-ignore` on the tracker: no file ignored | `proof-for-publish/QubesOS__qubes-app-linux-split-gpg__disallow-trusted-key/` |
| Tracker note (not submitted) | `--trust-model` from clients, left out of the PR | `notes/trust-model-note.md` |

The proof folder documents the reviewed tree (A). Publish it together with the PR once the decision is made.

## Council record

| Round | Kind | Critic (actual model) | Result | Answers |
|---|---|---|---|---|
| 1 | plan | GPT 6.3 Astra | blocking (4), answered; option A narrowed to encrypting requests | `COUNCIL/SPLIT-GPG-11398-PR/round-1/RESPONSES.md` |
| 2 | patch | GPT 6.3 Astra | blocking (4), answered; tests compare validity and ownertrust, short-option regex removed, messages rewritten | `round-2/RESPONSES.md` |
| 3 | shape on tree `dc7edf09` | GPT 6.3 Astra | shrink (2 blocking); held | `round-3/RESPONSES.md`, `round-3/TREE.txt` |

## Models used for each step (from this lane's transcript: 226 assistant messages, all `claude-opus-5-5`, no refusal fallback)

| Step | Model |
|---|---|
| duplicate search, plan, council answers, lane notes | Claude Opus 5.5 |
| fix code, tests, commit messages | Claude Opus 5.5 |
| build script, test harnesses, integration adapter, end-to-end runs | Claude Opus 5.5 |
| proof README, tracker note | Claude Opus 5.5 |
| critique of the plan, the patch and the final tree (rounds 1 to 3) | GPT 6.3 Astra |
| finding and first verification of the issue (earlier lanes) | on the issue's proof page: finder not recorded, verification Gemini 4 Carbon |

## style-check

- `--kind commit-msg`, both commits: 0 failures. The S11 `dash_semicolon` warnings are the `--` of GnuPG option
  names, which have to stay as spelled. INFO prompts (S2, S3) re-read and kept.
- `--kind shape` on the branch: 0 failures. WARN size, 35 changed non-test lines: the refusal for commands that
  don't encrypt (asked for in council round 1) needs the two flags and the check after the loop, and the file
  handles both forms of every option it drops or maps.
- `--kind issue` on the proof README: 0 failures, 0 warnings.

## C8 (code final check), rows before queueing

1 guide read before the first edit: yes. 2 allowed to send: demonstrated security issue, issue open, no duplicate.
3 reproduced on main 7cf7339: yes. 4 owner note: yes (NOTES.md). 5 duplication counts: NOTES.md. 6 review findings
triaged: RESPONSES.md of rounds 1 to 3. 7 size: 35 lines, reason above. 8 lint and tests: as above, packaging
files unchanged. 9 three arms in the repository fixtures: yes. 10 built as shipped and run, must-keep-working
list passed: yes. 11 commit messages clean, no co-author trailer: yes. 12 shape review says ship: NO (shrink), so
the item is held. 13 signature: the judge's. 14, 15: n/a. 16 text: not written yet.

## Things the orchestrator should know (shared hosts)

- 02:19:37 to 02:26:52Z on perf2bm: one `qubes.tests.run` window with qubesd stopped, under `/root/e2e/LOCK`. The
  test process served the qubesd sockets and handled EXP-U73's admin calls, starting its qubes from
  `qubes-test.xml`. I stopped it, wrote a note for EXP-U73 in perf2bm's SWAP.log (02:29:35Z), and ran the
  repository tests through `scripts/integ-adapter.py` (qubesd untouched) from then on. EXP-U73 may want to recheck
  results from that window.
- From 02:34:13Z EXP-U73 runs a dom0 clock-skew experiment on perf2bm (dom0 clock moved by up to years for about
  15 s at a time). It caused one false failure of `test_090` here (explained in the proof README). Other lanes'
  tests that compare dom0's clock with a qube's will see the same on that host.

## Clean-up

- perf2bm: all qubes, templates and policy files of this lane removed (0 left), no dom0 package changed; SWAP.log
  END line 03:03:25Z. Kept: `/root/e2e/SG11398` logs and scripts (164 KB).
- perf3bm: its three templates and the test qubes and policy file removed (0 left), qubesd never stopped, no dom0 package changed; SWAP.log END line 03:19:48Z. Kept: `/root/e2e/SG11398` logs and scripts (64 KB).
- aws2 (this host): podman image `sg11398-f44-build` and scratch under `/srv/lanes/SG-S16-split-gpg-11398/scratch`.
