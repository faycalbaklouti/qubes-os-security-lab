# PLAN: publish audit EXP-U45 (qubes-ansible and the qubesos.setup collection) in the tracker

Author: anthropic/claude-fable-5-2 (lane FINDINGS-EXP-U45-A2). Repository: faycalbaklouti/qubes-os-security-lab, base c195cf93.

Problem: the audit's two security findings, five collection bugs and four hardening gaps, plus the verifier's corrections and the clean areas, are not in the public tracker yet. The user asked for every finding to be published, whatever its upstream state.

Pages (all new; no existing page edited):
- advisories/02-outside-threat-model-worth-fixing/87-MEDIUM-OPTIN-... (qubes-ansible name reuse, sec:mid, Salt twin qubes-issues#11412)
- advisories/02-outside-threat-model-worth-fixing/88-LOW-OPTIN-... (split GPG import without prompt, sec:low, PR qubes-ansible-collections#5)
- docs/audits/exp-u45-2026-12-14.md (every finding with verdict, tag, where it went; corrections; issue triage; clean areas; environments)
- proofs/QubesOS__qubes-ansible__unique-mgmt-dispvm/ (new), proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/bare-metal-run/ (subfolder of the existing PR proof), proofs/QubesOS__qubes-ansible-collections__policy-and-playbook-bugs/ (new), proofs/QubesOS__qubes-ansible__qubes-proxy-hardening/ (new): README written from the raw logs, raw logs verbatim apart from the role-name and host-name scrub.

Options considered:
A. One advisory per security finding in folder 02 (opt-in Qubes components), one audit notes page, four proof folders. Chosen: matches the tracker's layout (84-LOW-OPTIN, 86-LOW, docs/audits/exp-u64) and the brief.
B. Put the split GPG bare-metal run in a second top-level proof folder. Rejected: the brief says reuse an existing proof folder; a subfolder keeps one folder per finding and leaves the PR's README untouched.
C. Publish the finder's driver scripts. Rejected: they carry the planting steps; the logs make the result checkable without them.

Evidence rules applied: every number quoted comes from a raw log in the proof folder or from the source at the audited commit; the verifier's corrections win (no secret theft shown; split GPG default is denial, not a prompt); claims the logs don't support are narrowed and said so (split SSH move never completed; qsvc file content not captured; bare-metal SIGKILL/shutdown/patched-filter/broken-GUI arms failed on a leftover vault file; unit tests don't exercise the management-qube caller path).
