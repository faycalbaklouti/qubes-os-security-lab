# Held: EXP-U3-ver-fwupd-jcat-issue (judge lane JQ13-U3, 12 Dec 2026)

Verdict: **held, not posted. fwupd's issue tracker does not accept issues filed by AI agents.**

fwupd switched to form-only issues on 14 Nov 2026 (`27ace80ffe`, "trivial: Switch issues to a form based flow",
Mario Limonciello). `.github/ISSUE_TEMPLATE/config.yml` has `blank_issues_enabled: false`, and every bug form
starts with a required checkbox:

> Human confirmation. Issues are for people to discuss with people.
> [x] I am a human filing this issue myself, and it was not generated or submitted by an automated tool or AI agent.

Our issue would be written and submitted by an agent. The REST/GraphQL API skips the form, so we could post anyway,
but that gets around the project's stated rule for issues. Our rules say not to do that ("never get around
human-verification steps", "if a project blocks us, that's okay... don't work around the block"). So nothing was
posted, and nothing was logged with `log_action.sh`, because there was no public action.

Live checks, 12 Dec 2026:
- Duplicates: none in fwupd/fwupd for jcat + qubes, `_jcat_verification`, or contrib/qubes signature. #8821, #9938,
  #10268 and #2710 are related but closed. **#9933 is still open** ("qubes-fwupdmgr doesn't find the updates available
  on LVFS"). #10268 was meant to fix it with the `[-89]` PQ workaround. Our F44 libjcat 0.2.6 run shows genuine LVFS
  metadata still rejected, this time with `[-50]`, which may be the same symptom on newer libjcat (not verified against
  that reporter's setup).
- Our only earlier fwupd item, PR #11575 (Heads over Tor), was **merged** by hughsie on 11 Dec. PRs have no human
  attestation in `pull_request_template.md`. Issues do.

Clarity review of the draft (for whoever uses it later): it is good as written. The lead is two plain sentences, the
table carries the decisive F44 rows (B, D, E accepted; genuine `[-50]` rejected), and the impact paragraph is honest
(daemon re-checks on `refresh`; `update-heads` untested; R4.3.2 ships patch 0011 and isn't affected). One fold, proof
link `4754696`, disclosure last. Only change I'd make: add one sentence linking #9933/#10268 to the `[-50]` result.

What would unblock it (the orchestrator or the user decides, not this lane):
1. **A tested PR on fwupd/fwupd** (PRs aren't gated, and hughsie merged #11575): port Qubes patch 0011's approach
   (detached `.p7b`, `openssl cms -verify` on the exact bytes), or require a PKCS#7 `PASSED` result for exactly the
   received file, tested end to end with F44 libjcat 0.2.6. That fixes both the missing signature requirement and the
   `[-50]` rejection. It's real code work for a new lane, and the notes say marmarek, hughsie and 3mdeb should pick
   the design. A PR also carries the same report, so the user should confirm this isn't "another channel for the
   same submission".
2. **The user files the issue themselves** as a human, using the draft.
3. Otherwise it stays published in the tracker only (proof `4754696`), recorded as not submitted because of fwupd's
   issue policy.

Not suggested: filing on qubes-issues. R4.3.2 isn't affected (fwupd-qubes-dom0-2.0.16-3 carries patch 0011). The
only Qubes-side risk is losing 0011 when Qubes moves to fwupd 2.1.x, which is a packaging note for QubesOS/qubes-fwupd
at that time, not a bug today.

Draft (unchanged): `EXP-U3-ver/planned/fwupd-issue-title.txt`, `EXP-U3-ver/planned/fwupd-issue-body.md`.
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4754696e71b3ba5574576f3480376e53dcda521c/proofs/fwupd__fwupd__contrib-qubes-jcat-unsigned/README.md
