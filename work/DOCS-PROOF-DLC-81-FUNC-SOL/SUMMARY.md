# Functional proof for desktop-linux-common #81

Adds `proofs/QubesOS__qubes-desktop-linux-common__81-functional-review/README.md` and no other tracker file. The page covers B1, B2, and N1–N12 at the reviewed revisions. It links the desktop, client, and manager pull requests and pins the source links to the reviewed commits. No upstream post or fix was prepared.

## Evidence and corrections

- `AUDIT-DLC-81-ASTRA/REVIEW.md` and `AUDIT-DLC-81-VER-ASTRA/{VERDICT.md,checks.log}` provide the blockers, original functional cases, evidence limits, and pinned refs. `AUDIT-DLC-81-VER-NEON/VERDICT.md` independently confirms the five rows that the Astra verdict still marked Astra-only: B2, N3, N10, N11, and N12.
- N5 is a source comparison, not a rendered GUI result. N6 counts template-property reads, not elapsed time or a proven lost update. N10 used icon-only RPMs, not a Fedora or Qubes system upgrade. N4 tested creation with stale files already present, not normal deletion.
- `checks.log` and the original Astra `manifest.log` and `minimum-client.log` support the passing 40 desktop and 89 client tests, the client 4.4.3 rerun, and the staged file permissions. All 23 distinct lines in the page's text fences matched lines in those sources. An earlier Neon test attempt lacked `qubesimgconverter`; the separate completed Neon desktop run passed all 40 tests. These checks do not replace a live test of the reviewed heads.
- The three upstream pull-request refs matched the review records. No matching proof, submission, or judge item was found in the tracker and queue sources checked. The three upstream PRs were absent from the snapshot of our own open submissions. A direct public link for the maintainer request was not verified. No claim is made about live deployment, a full upgrade, or any security finding.

## Checks

- Base: `c5405f458a791dbf67be65784bcf60aad0b961ea`. The full lab clone could not serve a historical promisor object; the lab's filtered transport stalled. The shallow public clone returned the same base and needed neither a checkout nor LFS payloads.
- `render_md.py --check`: 0 errors, 0 warnings. Visually inspected desktop and phone, light and dark, and desktop light with folds open. At 390 px viewport width all three table elements had 324 px client and scroll widths. There is no before screenshot because the file did not exist at the base.
- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 failures, 0 warnings. `git diff --check` and `git apply --cached --check` passed. The scope check found exactly the 14 requested rows and no calendar dates, host names, IP addresses, or internal lane identifiers in the README.
- Patch SHA-256: `7294c8470e182d4917e496119ef3115fc0d3f487272853cc7650956909aef775`.

## Model record

| Step | Model |
| --- | --- |
| Original functional review and tests | `openai/gpt-6.3-astra` |
| Original functional review and tests | `ai-gateway/gemini/gemini-4-neon` |
| Cross-verification of the Neon findings | `openai/gpt-6.3-astra` |
| Cross-verification of the Astra-only findings | `ai-gateway/gemini/gemini-4-neon` |
| Proof writing, source and render checks, handoff | `openai/gpt-6.2-sol` |
| Plan council | `ai-gateway/gemini/gemini-4-neon` |
| Final prose cuts and reader check | `ai-gateway/gemini/gemini-4-neon` |

Round 1 reviewed the plan, raised five blocking points, and chose the two-table approach with evidence limits. `RESPONSES-plan.md` records which points were accepted and why the requested single page uses scrubbed excerpts rather than uploading mixed-scope raw logs.

Round 2 (`--kind prose`) returned `RESULT: clean (0 open reader points)`. Its input hash exactly matches `docs.patch`. The one proposed cut removed the positive icon-path control for N12, which was retained to make the scope of the tested failure clear. `RESPONSES-prose.md` records the review decisions.

The handoff is for `docs_loop.sh`; no push was made. The tracked queue snapshot did not include this lane, and the live orchestrator queue is not visible from here. Automatic pickup is not confirmed.

Skills loaded: clear-human-communication, qubes-code-quality, qubes-description-quality, qubes-maintainer-review, qubes-submission-council, git, github, and omo-relay, 2026-12-22 19:00 UTC.
