# PLAN: publish the remaining dom0 core and Xen notes in the tracker (FINDINGS-R2-CORE-A2)

Problem: four audit results of 13 and 14 December 2026 have no public page yet: the EXP-U23 duplicate verdict
(disposables keep the default GUI and audio qube tags, QubesOS/qubes-issues#11371), the EXP-U23 metadata leak to a
limited GUI domain (`admin.vm.Stats` on release4.3, `admin.pool.volume.List` on release4.3 and main), the EXP-U26
xenoprof build option, and the two ordering bugs of the #11352 work. The user asked that every finding is in the
tracker, whether or not it went upstream.

Writer: Claude Fable 5.1 (this session; the writer gate replaced Fable 5.2). Base: tracker main 043a9c61.

## Options

A. One audit notes page only (`docs/audits/dom0-core-and-xen-notes-2026-12-13.md`), every finding in its table,
   proofs linked. Trade-off: the metadata leak then has no page with the four grounds, the check and the workaround,
   which every other cross-boundary finding in folder 02 has.
B. The notes page plus one advisory in folder 02 for the metadata leak, plus proof folders for the leak, the
   duplicate reproduction and the xenoprof item. Trade-off: one more page to keep up to date; the duplicate gets a
   proof folder although the claim is not new.
C. As B, but no proof folder for the duplicate (its logs stay in the lane record). Trade-off: a reader can't check
   that the duplicate verdict rests on a live run.

Chosen: B. The tracker's rules (AGENTS.md section 4) give folder 02 to "defense-in-depth / hardening ... bugs still
worth fixing upstream", and every cross-boundary item there has an advisory with the check and the workaround
(advisories 77, 84). The duplicate's proof folder is small (two scripts, two logs) and shows what a limited GUI
domain could and could not do with the stale tag, which the issue's own proofs don't cover.

## What each page says first

- Advisory 89 (LOW, opt-in): the four grounds in the first paragraph; the tag stays `bug:low` as both review passes
  judged it (metadata only; no data read, nothing changed); the classification line says why, and names advisory 77
  as the nearest precedent that went the other way. Then the check, the workaround (none that keeps the GUI domain
  working: the Stats call is fixed on main; the volume list has no fix; a user can deny the two services for the GUI
  domain in a policy file), the verify command, the fix state (main 4c9e3d0b for Stats, no upstream fix or report
  for the volume list, not sent: code analysis, no user report).
- Notes page: lead with the one result that matters (the volume list), then the table of every finding of the three
  audits with verdict, tag and where it went, including the two already published (U23-01 withdrawn after the
  maintainer's answer, U23-04 PR #1032 open), the three #11352 items (links to the existing audit page, advisory 78
  and proofs), then what was checked and found clean (the property tests, the Xen files), then not covered.
- Proof READMEs: what was shown first, setup with versions and KSM, how to reproduce, observation, not tested,
  role names for the lab qubes, models per step.

## The 11352 items

Both are already on `docs/audits/exp-11352-order-2026-12-14.md` (with proofs and advisory 78). The notes page links
them and repeats only the verdicts; the verification pass's verdict (advisory 78, `sec:low`) wins over the first
pass's "not observed in 10 runs".

## Council

One prose round on the combined diff (`--kind prose`), more rounds until clean, at most three.
