# SPLIT-GPG-11398-PR: fix PR for QubesOS/qubes-issues#11398 (QubesOS/qubes-app-linux-split-gpg)

Result: held again. The orchestrator kept the reviewed tree `dc7edf09` (option A, with the sops mapping) and granted
shape round 4 on it (GRANT-ROUND-4, 17 Dec 14:36Z). Round 4 (GPT 6.3 Astra) says shrink again, with 2 blocking points,
so I stopped as the resume note asked: no PR text, no prose rounds, no queue item, and the proof folder is not offered
for publishing. A judge can't queue this tree, because the shape review has to say ship for the exact tree
(qubes-code-quality C5.4, C8 row 12).

## Round 4 in short

- The critic accepts that the shrink breaks sops: "The sops regression is real (`20-mixed.log:12-16`)" and "The smaller
  fix breaks sops encryption, as the supplied log demonstrates."
- It still asks to remove the mapping, because it "silently expands trust beyond the requested key". It reproduced this
  on GnuPG 2.4.4: encrypting to an unrelated key B with `--trusted-key A` fails (exit 2, no ciphertext), and with
  `--always-trust` it works. On #31: the merged sops support "establishes the compatibility requirement, not permission
  to change other callers' trust decisions".
- I have no maintainer evidence against that point. No maintainer has said anything about the design (the issue asks
  "Would you accept this approach as a PR?"; DemiMarie's comment of 14 Dec takes no side), and marmarek's position on #61
  (map an option only where it means the same, otherwise refuse) supports the critic for callers that name more than
  one recipient.
- Every point is answered in `COUNCIL/SPLIT-GPG-11398-PR/round-4/RESPONSES.md`; tree record in `round-4/TREE.txt`.
- Thread and duplicates re-checked at 14:40Z: #11398 has no new comment and no linked PR (live timeline: the only later
  reference is our tracker commit 4c0ba0b), the repository has 0 open PRs, and nothing in submissions.md or the queue.

## The decision for the orchestrator

| | A: this tree | B: the shrink (shape critic, rounds 3 and 4) | C: map only where it means the same |
|---|---|---|---|
| client can plant trust in the backend | no | no | no |
| sops encryption through the wrapper | works (shown live) | fails, "Forbidden option: --trusted-key" (shown live with main's wrapper) | works (not written) |
| caller with `--trusted-key A` and another recipient | that recipient's validity isn't checked | refused | refused |
| changed non-test lines | 35 | 1 | about 50 (estimate) |
| can be queued | no, unless a maintainer answers the issue's question in its favour (that link is what the shape review asks for) | after one shape round on the new tree | after a patch round and a shape round, and the shape critic may still ask for the one line |

My recommendation: B. It is the smallest fix of the security issue, in the layer the maintainers send people to (#4,
#107), and it is the tree the other-family shape review accepted twice. The brief allows it if "the PR must say exactly
what changes for sops users", so the PR text would say that sops encryption through the wrapper fails with
"Forbidden option: --trusted-key" as soon as the backend's or the client's template has the update (decryption keeps
working). It would then ask
the maintainer directly whether the wrapper should keep sops working, with A's mapping (built and tested here, with its
multi-recipient cost) or with C. That puts the trade-off to the person who owns it (AGENTS.md 7e), and marmarek on #79
called split-gpg v1 "not worth investing too much time". If you'd rather keep sops working without a maintainer's
answer, C is the design that follows #61, at the cost of more wrapper code and two more rounds.

What each choice needs:

- B: drop the wrapper hunks from the fix commit and test_091 from the test commit, write both messages again, build the
  RPM, and run the built package once on Qubes OS 4.3.2: the trust change from a patched client and from main's client,
  normal use (sign, verify, encrypt, `git commit -S`), and sops through the wrapper failing with "Forbidden option". The
  main and reverted arms and test_090's three-arm results carry over (same `src/` change, and test_090 doesn't use the
  wrapper). Then `GRANT-ROUND-5` for one shape round on the new tree (its patch files carry the new messages), a proof
  README rewritten for B, the PR text with its prose rounds (item `SPLIT-GPG-11398-PR-body`), and the queue item.
- C: new wrapper code by Claude. It records the recipients (`-r`, `--recipient`, `--recipient=*`) and maps
  `--trusted-key K` to `--always-trust` only when the request encrypts to exactly one recipient whose fingerprint ends
  with K. It refuses everything else, including `-R`, `--hidden-recipient`, `--encrypt-to` and grouped flags. Then new
  tests, the three builds and the full live re-proof, `GRANT-ROUND-5` (patch) and `GRANT-ROUND-6` (shape).
- A: wait for a maintainer's answer on #11398; nothing to do in this lane until then.

For any of them, the PR text should also say that keys which earlier requests left ultimately trusted stay that way
until they are reset, as the issue's workaround describes. This follows from the issue's persistence result; it was not
tested after the fix.

## What was done

| Step | Result | Where |
|---|---|---|
| Duplicate search | none: no split-gpg PR about `--trusted-key` (search of 124 PRs; again 17 Dec 14:40Z), #11398 has no linked PR, nothing in submissions.md or the queue | `NOTES.md` |
| Plan | options A to D, maintainers' evidence, decision | `PLAN.md` |
| Patch | `a325bb7` Disallow --trusted-key (fix), `591be64` tests: add tests for --trusted-key; author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned, no Co-authored-by; tree `dc7edf09085887e75792ad200c5e80270d8785ce`; base main `7cf7339` (2.0.89) | `patch/`, `out/qubes-app-linux-split-gpg-disallow-trusted-key.bundle` (head 591be64 on `refs/heads/fix/disallow-trusted-key`, needs 7cf7339) |
| Build checks | `make -C src` with `-Werror`, `bash -n`, `py_compile` pass on main and on the branch; black at 80 columns: no new differences | proof `logs/00-build-checks.log` |
| Builds | RPMs from `rpm_spec/gpg-split.spec.in` in a Fedora 44 container: main, the branch, the fix reverted (`37c88cc`) | proof `build/` |
| End-to-end, three arms (bare-metal Qubes OS 4.3.2) | main and reverted: client A's `--trusted-key` makes client B's check go `TRUST_UNDEFINED` to `TRUST_ULTIMATE`; the branch: refused, also with main's client binary (backend check), B stays `TRUST_UNDEFINED` | proof `logs/10-*`, `11-*`, `12-*` |
| Normal use | clearsign, detached sign, encrypt/decrypt, `git commit -S`/`verify-commit`, sops 3.13.3 round trip: all work on all builds; after sops the recipient stays `TRUST_UNDEFINED` only with the branch | same logs |
| Mixed versions | fixed backend + old client: sops encryption fails "Forbidden option"; old backend + new client: works | proof `logs/20-mixed.log` |
| Repository tests (adapter, second bare-metal host, 0 clock changes) | new tests: main FAIL, branch ok, reverted FAIL; whole `TC_00_Direct` class with the branch: Ran 16 tests in 972.586s, OK (`test_080_option_parser` included) | proof `logs/integ2-*.log` |
| Shape round 4 on the same tree | context with the live sops failure under the shrink and the maintainers' merged code; verdict shrink, held | `council-context-r4.md`, `council-r4.log`, `COUNCIL/SPLIT-GPG-11398-PR/round-4/` |
| Proof folder | documents tree A; README by Claude Opus 5.5; style-check `--kind issue` 0 failures, 0 warnings; `git check-ignore` on the tracker: no file ignored; no lab host names, IP addresses or instance IDs in it (re-checked 14:47Z) | `proof-for-publish/QubesOS__qubes-app-linux-split-gpg__disallow-trusted-key/` (not for publishing until the design is settled) |
| Tracker note (not submitted) | `--trust-model` from clients, left out of the PR | `notes/trust-model-note.md` |

## Council record

| Round | Kind | Critic (actual model) | Result | Answers |
|---|---|---|---|---|
| 1 | plan | GPT 6.3 Astra | blocking (4), answered; option A narrowed to encrypting requests | `COUNCIL/SPLIT-GPG-11398-PR/round-1/RESPONSES.md` |
| 2 | patch | GPT 6.3 Astra | blocking (4), answered; tests compare validity and ownertrust, short-option regex removed, messages rewritten | `round-2/RESPONSES.md` |
| 3 | shape on tree `dc7edf09` | GPT 6.3 Astra | shrink (2 blocking); held | `round-3/RESPONSES.md`, `round-3/TREE.txt` |
| 4 | shape on the same tree (granted) | GPT 6.3 Astra | shrink (2 blocking); held | `round-4/RESPONSES.md`, `round-4/TREE.txt` |

## Models used for each step

From this lane's transcripts: the first sessions had 226 assistant messages, all `claude-opus-5-5`; this session
(17 Dec from 14:36Z) has 33 so far, all `claude-opus-5-5`, with no refusal fallback and no errors.

| Step | Model |
|---|---|
| duplicate search, plan, council answers, lane notes, round-4 context | Claude Opus 5.5 |
| fix code, tests, commit messages | Claude Opus 5.5 |
| build script, test harnesses, integration adapter, end-to-end runs | Claude Opus 5.5 |
| proof README, tracker note | Claude Opus 5.5 |
| critique of the plan, the patch and the final tree (rounds 1 to 4) | GPT 6.3 Astra |
| finding and first verification of the issue (earlier lanes) | on the issue's proof page: finder not recorded, verification Gemini 4 Carbon |

## style-check

- `--kind commit-msg`, both commits: 0 failures. The S11 `dash_semicolon` warnings are the `--` of GnuPG option
  names, which have to stay as spelled. INFO prompts (S2, S3) re-read and kept.
- `--kind shape` on the branch, run again 14:42Z: 0 failures. WARN size, 35 changed non-test lines: the refusal for
  commands that don't encrypt (asked for in council round 1) needs the two flags and the check after the loop, and the
  file handles both forms of every option it drops or maps.
- `--kind issue` on the proof README: 0 failures, 0 warnings.
- No PR text was written, so there is no `--kind pr-body` result.

## C8 (code final check), rows before queueing

1 guide read before the first edit: yes (again 14:39Z). 2 allowed to send: demonstrated security issue, issue open, no
duplicate. 3 reproduced on main 7cf7339: yes. 4 owner note: yes (NOTES.md). 5 duplication counts: NOTES.md. 6 review
findings triaged: RESPONSES.md of rounds 1 to 4. 7 size: 35 lines, reason above. 8 lint and tests: as above, packaging
files unchanged. 9 three arms in the repository fixtures: yes. 10 built as shipped and run, must-keep-working list
passed: yes. 11 commit messages clean, no co-author trailer: yes. 12 shape review says ship: NO (shrink in rounds 3
and 4), so the item is held. 13 signature: the judge's. 14, 15: n/a. 16 text: not written.

## Things the orchestrator should know (shared hosts, from the earlier sessions)

- 02:19:37 to 02:26:52Z on perf2bm: one `qubes.tests.run` window with qubesd stopped, under `/root/e2e/LOCK`. The
  test process served the qubesd sockets and handled EXP-U73's admin calls, starting its qubes from `qubes-test.xml`. I
  stopped it, wrote a note for EXP-U73 in perf2bm's SWAP.log (02:29:35Z), and ran the repository tests through
  `scripts/integ-adapter.py` (qubesd untouched) from then on. EXP-U73 may want to recheck results from that window.
- From 02:34:13Z EXP-U73 ran a dom0 clock-skew experiment on perf2bm (dom0 clock moved by up to years for about 15 s
  at a time). It caused one false failure of `test_090` here (explained in the proof README). Other lanes' tests that
  compare dom0's clock with a qube's will see the same on that host.

## Clean-up

- perf2bm: all qubes, templates and policy files of this lane removed (0 left), no dom0 package changed; SWAP.log END
  line 03:03:25Z. Kept: `/root/e2e/SG11398` logs and scripts (164 KB).
- perf3bm: its three templates and the test qubes and policy file removed (0 left), qubesd never stopped, no dom0
  package changed; SWAP.log END line 03:19:48Z. Kept: `/root/e2e/SG11398` logs and scripts (64 KB).
- This session started no VM or qube. aws2 (lane host): podman image `sg11398-f44-build` and scratch under
  `/srv/lanes/SG-S16-split-gpg-11398/scratch`, kept for a B or C rebuild.
