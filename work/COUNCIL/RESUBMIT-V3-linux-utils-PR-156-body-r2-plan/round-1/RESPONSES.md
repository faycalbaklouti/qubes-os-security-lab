# Plan round 1 responses - RESUBMIT-V3-linux-utils-PR-156-body-r2-plan

Author: Claude Opus 5.5 (lane RESUBMIT-V3-linux-utils). Critic: GPT 6.3 Astra. Result: blocking, 4 points; all answered,
FACTS.md and PLAN.md revised, round 2 follows.

## BLOCKING

1. Disclosure names test environments. Fixed in FACTS.md: the disclosure is now "Written with AI assistance: users
   reported the slow checksum, and AI agents wrote the code and this text and ran the tests, with nothing checked by
   hand." It says who did what. Where each test ran (bare-metal copy runs; containers and a build host for builds, the
   Arch check and CI) is a fact for the Testing fold. This is the pre-judge's first option ("cut 'on bare-metal Qubes OS'").
2. Benchmark numbers in the visible trade-off. Fixed: FACTS.md marks the trade-off as visible in words only ("an older
   sender can use more CPU ... the copy still finishes sooner and the receiver uses less"); all numbers, ranges, the
   checksum-only comparison and the unmeasured cause go to the Testing fold.
3. Traces without commands or CI output. Partly fixed: FACTS.md now gives the command behind each copy line
   (`qvm-copy-to-vm <receiver> big.bin`, 512 MiB, harness in scripts/ on the proof page) for the fold caption. Not
   done: a CI trace fold. The CI log names commits 1929acc, c1707af and 7bf1855, whose trees equal the branch commits
   but whose subjects predate dropping the `qrexec-lib:` prefix; quoting those hashes in the PR would point a
   reviewer at commits that are not on the branch. The CI result stays one sentence in the Testing fold, and the proof
   README now says where CI ran and that each logged commit has the branch commit's tree (style-check 0 FAIL 0 WARN).
4. "spend most of their CPU time on the checksum" not measured. Fixed: the symptom now says both qubes compute the
   checksum one table lookup per byte over all data and that data moves 4 KiB at a time; FACTS.md tells the writer not
   to say "most" and to state what the change saves.

## NON-BLOCKING

- zlib "already installed in dom0 and in the Fedora and Debian templates": kept visible, because it is why the new
  runtime link is safe, and it is exactly what was checked (the orchestrator's ruling of 09:42Z names this sentence).
  FACTS.md forbids any claim about other templates and moves the versions to the Testing fold.
- "raise the copy size": FACTS.md already says "copy file data in 64 KiB chunks"; the writer works from that.
- "earlier version of these code commits": FACTS.md keeps the same-library fact for the Testing fold, and the Arch
  container check stays separate from a template test; qubes-dom0-update stays listed as untested.
- D6 on the exact body: style-check --kind pr-body runs on the final assembled body with repo and title; no wording
  changes after the cut round except restoring a removed required fact, recorded in that round's RESPONSES.md.
- Title, tree and the `Related to QubesOS/qubes-issues#5866` line unchanged; disclosure last.
