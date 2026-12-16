# RESUBMIT-V3-linux-utils lane notes

Model of this session: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5, lane.conf "anthropic/claude-opus-5-5 high").
Writer gate: Fable 5.2 constrained; this lane runs on Opus 5.5.

skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council (and clear-human-communication rules via the description skill and AGENTS.md) 2026-12-16T04:42Z
guide read: qubes-linux-utils 2026-12-16T04:42Z (references/repos/qubes-linux-utils.md); first edit 04:45Z.

## C8 evidence, #156

1. guide read before the first edit (04:42 < 04:45).
2. Existing open PR (not a new submission); problem reported by users (QubesOS/qubes-issues#5866; #7546 closed as its
   duplicate). No unanswered review. Not a duplicate: our only PR for this (submissions.md line 212).
3. Base: main 3272160 (fetched 16 Dec). Old head was on caf6beb.
4. Owner note: DECISION.md "Owner". Helper reused: zlib (gptfixer, debian/control).
5. Duplication: CRC-32 implementations in the repository: 2 on base, 2 on the old head, 1 on this branch.
6. Triage: council round-*/RESPONSES.md; shortstat before (old head) 5 files +531/-9; after 7 files +41/-105.
7. Changed non-test lines 134 (style-check WARN size): 102 are the deleted table and byte loop; added non-test lines 17.
   No smaller change removes the second CRC-32.
8. CI commands on main and on every commit: PR-156/unit/per-commit-ci.log, all exit 0. clang: fails on `-pie` in a
   compile step on main as on the branch (pre-existing, CI uses gcc).
9. Arms: new test passes on main's code, passes on the head, fails with the empty-buffer guard removed
   (unit/arms-and-sanitizers.log). gcc ASan+UBSan pass.
10. Built as shipped and run: earlier rework's bare-metal proof; this branch builds the same library byte for byte
    (unit/compare.log).
11. Commit messages: style-check commit-msg 0 FAIL 0 WARN each; no trailers; author/committer noreply.
12. Shape round: see council round 3.

## Found while working (not in this PR)
- The earlier rework's proof had a log named "revision-clang-werror" that ran gcc (Makefile sets CC=gcc). Removed from
  this lane's proof copy and its traces; the README now says clang can't build qrexec-lib because of `-pie` in
  compile steps (also on main). Not a PR: build-flag nit, no user impact.

## Lab state
No VM, qube or lab started by this lane. Scratch builds only under /srv/lanes/RESUBMIT-V3-linux-utils/work on aws2.

## Resume, 16 Dec: proof README rewritten (2026-12-16T07:28:03Z)

skills loaded: qubes-description-quality, clear-human-communication (qubes-code-quality not needed: no code edit) 2026-12-16T07:28:03Z
- proof-for-publish/QubesOS__qubes-linux-utils__156/README.md written again in this session by Claude Opus 5.5 from FACTS.md,
  the branch, unit-branch/ logs, PR-156/unit/compare.log and the run logs; no prose copied. The old README is kept at
  PR-156/proof-README-old-w2.md (outside the publish folder).
- Every number was recomputed from the raw lines (medians and ranges of the 6 copy rows and 3 follow-up rows match).
- Dropped: "rpm adds the zlib dependency to qubes-utils-libs by itself" (nothing on the page shows it).
- Corrected: the old README said an interrupted copy "left nothing behind". The 512 MiB run left big.bin in the updated
  receiver (probably a finished copy: unpack.c links the name only after all data arrived), and the 2 GiB run's last
  progress line was "sent 0/2097152 KB". The new README states both runs. The body's "an interrupted copy ... worked"
  still holds for the 2 GiB run (no file, no space used); body unchanged as instructed.
- style-check --kind issue: 0 FAIL, 0 WARN after fixing 5 W11 warnings (PR-156/logs/style-proof-readme.txt).
- Links: all relative links resolve; the verbatim lines match their logs once each; check-ignore shows only the
  !proofs/**/*.log re-include rule.
- Item: proof_author_lane = RESUBMIT-V3-linux-utils, one sentence added to notes. Body sha256 d8918304..., bundle
  291e1d0c..., tree 04cb1399 unchanged.
skills loaded: qubes-description-quality clear-human-communication qubes-submission-council 2026-12-16T09:04Z (hold fix: prose round 2 on PR-156 body)

## Hold fix r2, 16 Dec (2026-12-16T10:37:49Z)
skills loaded: qubes-description-quality clear-human-communication qubes-submission-council 2026-12-16T10:22Z (no code edit)
- Holds: round 1 (unreviewed narrowing of the zlib sentence; orchestrator 09:42Z: fresh prose_writer run + cut round 1 of -body-r2) and round 2 (disclosure claimed every test ran on bare metal).
- FACTS.md corrected (old copy FACTS-before-r2.md); PLAN-body-r2.md; plan rounds 1-2 of RESUBMIT-V3-linux-utils-PR-156-body-r2-plan (GPT 6.3 Astra, blocking, all points answered).
- prose_writer.py answered on claude-opus-5-5 (WRITER-OUT line). Cut round 1 of RESUBMIT-V3-linux-utils-PR-156-body-r2: clean. Final body sha256 823030c4..., title unchanged.
- Found: the published per-commit CI log names commits 1929acc/c1707af/7bf1855 (subjects with the old `qrexec-lib:` prefix); their trees fd5644b2/d4f0e722/04cb1399 equal the branch commits dd1564e/db79a67/442aee1. Proof README now says so and lists the CI commands (needs republish).
- No VM or qube started.

