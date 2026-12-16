# FINDINGS-EXP-U48-A2 plan

Problem: the EXP-U48 audit (Heads booting Qubes OS 4.3.2, the fwupd Heads updater, Anti Evil Maid on TPM 2.0) found
nine things and checked several defences, but nothing of it is in the public tracker yet. The finder's last turn ran on
Gemini, so its staged proof folders have no README and its tamper table has a Gemini-written row.

## Options
1. One proof folder per finding (nine folders). Every Heads finding comes from the same VM and the same 2 MB serial
   log, so this copies the log many times and splits one test run into pieces.
2. One proof folder per test setup (chosen): the Heads VM, the fwupd dom0 lab and the Anti Evil Maid VM. Each README
   names the findings it supports with log lines and screenshots. The two findings that already have tracker proofs
   (heads#2280, the jcat check) link the existing folders instead of repeating them; the builder of the crafted ISO is
   left out because the #2280 proof already has one.
3. Put everything on the audit page. Too long, and advisories need their own pages by the tracker rules.

## Pages
- Advisory 08 (04-community-projects): upstream fwupd `update-heads` accepts metadata without a signature (`sec:low`).
- Advisory 09 (04-community-projects): unsigned trigger file softens the Heads tamper warning (`sec:low`, heads#1600).
- No new advisory for heads#2280: advisory 59 covers it; the audit page links it and the new screenshot.
- Audit page docs/audits/exp-u48-2026-12-14.md: table of all nine findings, what verification corrected, one short
  section per non-security finding, what was audited and how, what held up, what wasn't tested.
- Three proof READMEs (published from proof-for-publish/ on the lab host; docs.patch links them).

## Maintainers' preference (evidence)
Tracker pages follow the newest pages of the same kind: advisories/04-community-projects/05-LOW-seabios-... (grounds
first, then Am I affected, Workaround, How to check a fix, Fix state, Evidence) and docs/audits/exp-u64 and exp-u55
(findings table with What breaks, Verdict, Tag, Where it went, Record). The proof README rules in PROOF-RULES.md and the
brief (what was shown first, setup with versions and KSM, how to reproduce, results, not tested).

## Corrections the pages must carry
- Verifier: the early return in `_check_updatevm()` is only on fwupd main, not in 2.1.8 to 2.1.10, so released 2.1.1 to
  2.1.10 reach the unsigned path; the jcat finding moves from `bug:low` to `sec:low`.
- Verifier: the first pass's one-line fix for the stale dialog would accept a tampered `/boot` after Continue.
- This lane: the forged ROM went to the scratch folder that stood in for `/boot/updates`, not to `/boot/updates`.

## Decision
Option 2. Council: one prose round on docs.patch plus the three proof READMEs (item FINDINGS-EXP-U48-A2).
