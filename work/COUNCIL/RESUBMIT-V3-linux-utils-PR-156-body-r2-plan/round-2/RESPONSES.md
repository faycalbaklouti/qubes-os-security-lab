# Plan round 2 responses - RESUBMIT-V3-linux-utils-PR-156-body-r2-plan

Author: Claude Opus 5.5 (lane RESUBMIT-V3-linux-utils). Critic: GPT 6.3 Astra. Result: blocking, 3 points.
No round 3 on the plan: the orchestrator ruled (ORCHESTRATOR-DECISIONS.md, 09:42Z) that the text goes through
prose_writer.py and one cut-only round as round 1 of RESUBMIT-V3-linux-utils-PR-156-body-r2. That round reviews the
text written from this plan, and the two accepted blocking points are fixed in FACTS.md before it is written.

## BLOCKING

1. Missing CI trace. Accepted. FACTS.md now has a CI fold: the three commands of `.gitlab-ci.yml` checks:tests and the
   seven verbatim result lines of the last commit's block in unit-branch/per-commit-ci.log (lines 25-31), without the
   `==` hash line. The proof README now lists the same commands, says CI ran on a Linux build host and says each
   logged commit has the branch commit's tree (style-check --kind issue: 0 FAIL, 0 WARN).
2. "An interrupted copy ... worked" overstates. Accepted. FACTS.md drops it from the "all worked" list and states both
   runs as the proof page does: the 2 GiB run left nothing in either receiver but didn't show how much had gone
   through; the 512 MiB run left a file in the updated receiver, probably a finished copy, size not recorded.
3. Model list on the proof page. Rejected. The lane brief says: "Don't put a model list on the proof page yourself:
   before the pre-judge the pipeline writes a 'Models used for each step' table from that field into the proof page
   and points the body's proof links at that commit." The published page (tracker commit 7493ef3) already carries that
   table from the item's `models` field, which this lane updates for the new rounds.

## NON-BLOCKING

- Opening: accepted in substance; FACTS.md forbids "most" and gives the per-byte lookup and the 4 KiB loop as the cause.
  The exact wording is the writer's.
- Design: FACTS.md keeps the earlier slicing implementation in "Why this design" only as the reason zlib was chosen;
  the writer decides how much is visible, and the cut round can remove it.
- Dependency scope: accepted, "Fedora 44 and Debian 13 templates".
- Mixed-version cost: accepted; only the higher sender CPU is visible, "finished sooner / receiver used less" moved to
  the Testing fold as a median observation.
- Verification structure: bold `Testing and verification` spoiler first, CPU defined, "app qubes": accepted. Table in
  the fold: rejected; the lane standard of 15 Dec limits the fold to three to five plain sentences plus the decisive
  verbatim lines, and the full table is on the proof page.
- Evidence scope: accepted (bare metal, KSM off, containers, build host, Arch container only, no qubes-dom0-update).
- Copy traces: accepted; captions name the command and roles, round 1 of 5 is labelled as such.
- Disclosure wording: rejected in part. The brief requires the sentence to "say who found the bug, who wrote the patch
  and the text, and who ran the tests and where", so it keeps "users reported the slow checksum" and names both places
  (bare-metal Qubes OS and a build host), which the pre-judge allowed. This also answers round 1, point 1, where the
  environments had been dropped.
- Final review: body hash, style-check with repo and title, warnings answered in the prose round's RESPONSES.md.
