# DOCS-PROOFS-10-A2 plan: 26 proof READMEs in the public tracker

Problem: upstream issues, PRs and mails link these pages, often at a fixed commit, so a reader arrives to check
one claim. Several pages open with a long first-person paragraph, carry tables with 64-character hashes or five
and six columns that scroll sideways on a phone, use lab words (nested lab, L0, AWS host, lab qube names in prose),
and say nothing about what happened to the PR or mail since (ten PRs were reworked on 16 Dec and link newer
records; three mail series were refused, withdrawn in part or never reached their list; two libvirt reports and
one fwupd issue were held).

## Options

1. Light edit: correct stale facts and checker FAILs only. Low risk to facts; leads stay buried, tables stay wide.
2. The house skeleton of the docs lanes already published (DOCS-PROOFS-04-A2, c0a63342 and earlier) on every
   page: a title that states the claim, a lead of a few sentences (what was shown, on what, when, the decisive
   logs), a status paragraph when the item moved on, short sections, tables of at most four short columns, file
   lists with one line each, the pipeline's per-step model table byte for byte, then the models line and
   `Written with AI assistance.` last.
3. Option 2 for the older pages, and status lines plus light edits for the pages that are already in that style
   (uwt, lockdown-transaction, advisory-20, libvirt detach, the three vhci ISO pages, xen-blk), whose prose was
   written and reviewed in the last three days.

Choice: option 3. Evidence for the readers' preference: the user's request ("better prose and visual design for
clarity of the rendered markdown"); the brief (lead with what was shown and where the raw logs are, keep every
trace exact, no lab names); the published sibling rewrites that use this skeleton; marmarek's 15 Dec steer that
texts are for the package maintainer, not a newcomer. Rewriting the recent pages again adds risk and little.

## Rules for every page

- Fenced blocks and the pipeline models blocks stay byte for byte (`checks/verbatim_check.py` against the base);
  only a missing fence language may be added. No file, folder or linked anchor is renamed.
- Lab qube names in prose become roles (vault qube, management qube), with one sentence giving the names the logs
  use; names inside commands, policy lines, output, file names and screenshots stay as run.
- No "lab", "AWS", "L0", lane IDs or tool names in new prose; KSM keeps its statement of whether timing or memory
  mattered.
- Hashes of 64 characters move out of tables into lists. Tables keep at most four columns of short cells; long
  cell details move into sentences below the table.
- Status facts come only from docs/submissions.md, the 18 Dec 03:36 UTC GitHub snapshot, the JUDGE-QUEUE done and
  held records, the mail manifest and the newer proof pages, and SUMMARY.md cites each one.
- Screenshots are embedded only where they show the user-visible claim and were looked at (keepass after-trigger
  pair; advisory 20 keeps its one embed).

## Checks

render_md.py per page (desktop and phone, light and dark, folds closed and open) with `--check` clean; phone table
widths measured; style-check `--kind issue` with every FAIL fixed except inside verbatim blocks and pipeline
tables; fact check of numbers, code spans and links against the base; prose council rounds on docs.patch, one
critic of another family per round, at most three.

## Decision record

Option 3, as above. The plan itself does not go to the council: the brief asks for prose rounds on the combined
diff, and the round budget (three) goes to those.
