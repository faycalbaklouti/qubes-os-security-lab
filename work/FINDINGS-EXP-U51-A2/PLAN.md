# FINDINGS-EXP-U51-A2 plan

Problem: the results of audit EXP-U51 (doc recipes and forum guides) are not in the public tracker. The brief asks for proof folders, advisory pages for security findings, and one audit notes page, delivered as docs.patch.

Options considered for finding 01's proof: (a) add the finder's and verifier's revert runs to the existing test record of PR #102; (b) a new proof folder for the revert claim and link the existing record for the main bug. Chosen: (b). The existing record is the PR's linked proof and stays unchanged; the brief says to reuse an existing folder and to give each tested claim its own folder.

Options for the verifier's logs, which mix several findings: (a) copy each log into every folder it touches; (b) excerpts per folder; (c) one folder for the verifier's runs, with each finding page linking its sections. Chosen: (c). The logs stay whole and are copied once.

Folder and number of the advisory: 02-outside-threat-model-worth-fixing, next free number 84 (no other lane clone on aws2 holds an 84), LOW-OPTIN like the earlier opt-in pages. Not 01: the GUI domain is opt-in and rare, so it fails the QSB bar of "common installations".

Non-security findings, the downgraded one and the forum notes go on docs/audits/exp-u51-2026-12-14.md, each with its proof folder; the checks that held get one record folder.

Council: one prose round on the Markdown part of the combined diff (docs-pages.patch), with FACTS.md as context, until clean. The raw logs and scripts are scrubbed copies and are not put to the critic.
