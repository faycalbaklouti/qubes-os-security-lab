# FINDINGS-EXP-U66: plan for the tracker pages

Problem: the audit of tester drop 2 of Nio692001/qubes-bsd-guests (finder run on Gemini 4 Neon, verifier run on Claude Opus 5.5) has to be published in our tracker: one security finding (the same base-errata issue as drop 1, now shown live on drop 2 and reported as Nio692001/qubes-bsd-guests#1), six non-security findings, the verifier's corrections, and the checks that held (clipboard, audio, USB, doas, signatures).

Options considered:

1. A new advisory and new proof folders for every drop 2 finding. Rejected: the advisory 01-MEDIUM already covers drops 1 and 2, and drop 1 proof folders exist for SSH, install, USB, hygiene and the update check. Two pages for one finding confuse readers, and the brief says to reuse existing folders.
2. Update the existing advisory in place (drop 2 live results, the issue link, the maintainer's framing: a new template is meant to be updated after install, and nothing prompts that), add the drop 2 live results to the "Tester drop 2" sections of the existing drop 1 proof folders, and create new folders only for what has none: the updates proxy (new in drop 2), `qvm-open-in-vm` as root (new in drop 2), and the drop 2 checks that held. One new audit notes page ties it together. Chosen.
3. One big drop 2 folder with every log. Rejected: one folder per finding is the tracker's rule, and readers come to a finding from the notes table.

What the reader needs first: on the notes page, the one security issue and where it went, then a findings table with verdict, tag and record. Each proof page opens with what was shown, then setup (versions, KSM), how to reproduce, the decisive lines, cause, what was not tested, files. Full logs are linked, scrubbed of lab names, lane IDs and boot IDs.

Evidence rule: where the verifier corrected the finder, the verifier's verdict is used and the notes page says so. Claims of the finder's summary that its logs don't show are narrowed on the notes page.

Maintainer preference (our own tracker): pages follow the existing drop 1 pages and the exp-u64 notes (same headings, tables, model line, AI disclosure); index pages are left to the documentation lanes.
