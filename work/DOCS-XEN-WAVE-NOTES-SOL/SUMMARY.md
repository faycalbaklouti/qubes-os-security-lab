# Xen audit notes handoff

The patch adds `docs/audits/xen-per-file-2026-12-notes.md`. It changes
no Xen code, tracker index, advisory, or old audit record. The patch
records nine non-security notes, with one subsection per problem,
and a separate XSA-511 record correction.

## Coverage and sources

| Notes | Accepted record and coverage |
| --- | --- |
| B1 | `XEN-WAVE-TRIAGE-B1-FIX-ASTRA/{TRIAGE.tsv,TRIAGE.md,SUMMARY.md}`, accepted by `XEN-WAVE-TRIAGE-B1-REV2-20261222`. Credit2 `X44-0021-02` + `V-003-01`; libxl `X44-0216-03`; debug port `X44-0202-01`; existing pre-XSM note `X44-0159-01` / `V-001B-01`; reserved memory `X44-0133-01` + `X44-0159-02`; timestamps `X44-0212-05`. |
| B2 | `XEN-WAVE-TRIAGE-B2-CL-20261221/FINAL.md` and `FACTS-X44-0011-02.final.md`. Confirmed `XL-003/LAB.md` names `xen-hypervisor-4.22.0-1.18.fc41`, three nested boots, KSM off; 4.19.6 source only. |
| B3 | `XEN-WAVE-TRIAGE-B3-20261221/{SUMMARY.md,TRIAGE.md}`, accepted by `XEN-WAVE-TRIAGE-B3-REV2-20261221`. Legacy SSBD `X44-0322-01` + `V-009-02`; extraction `X44-0078-03`. |
| B4 | `XEN-WAVE-TRIAGE-B4-FIX-ASTRA/SUMMARY.md` and the record-correction portion of `FACTS-X44-0134-01.md`, accepted by `XEN-WAVE-TRIAGE-B4-REV2-20261222`. |

The libxl note preserves Step 1 guest reach and the Step 3 limit of one
copy per administrator-started guest. The page attributes the pre-XSM
note to the existing work rather than counting a new finding. Its
independent evidence is `work/XV-017/VERIFY.md:153,231` (88/88 Claude
Opus 5.5). The mixed work is `work/XV-001B/VARIANTS.md:7`. The
B1 conditional log-output records and other leads outside the
explicitly listed scope are not included.

The corrected locations are `work/EXP-U24-ver/SUMMARY.md:19` and
`work/EXP-U68/covered-clean.md:37,87`, checked at the pinned base.
The public section describes both records by topic and line number.
It links the pinned `work/` tree, not deep links whose paths carry
internal lane IDs that `style-check` flags. A separate edit to
cross-link the new page from those older files is a follow-up, not
part of this single-file patch.

The correction distinguishes upstream XSA-511, which fixed the missing
deferred flush in `populate_physmap()`, from the two pinned Qubes OS
snapshots that did not carry it. The Xen public advisory and the Qubes
OS advisory tracker were checked; the latter lists XSA-511 as not
affecting Qubes OS. The correction does not claim a change to this
assessment. A live stale-access impact remains unverified and gated.

I checked `docs/submissions.md`, the GitHub snapshot taken on
2026-12-22 at 13:28:47 UTC, queue metadata and done/held notes,
the retractions index, and the relevant tracker audit titles. The
closed Xen catch-all issue and console log-cap PR are not separate
submissions for these notes. No new issue, PR, reply, queue item
or mail was prepared.

## Verification and delivery

The base is `c26955c67a70131c8511afb863c38064e5a377dc`. A regular
clone failed because the lab checkout's promisor remote couldn't
supply a historical object. Two shallow clone attempts stalled.
I copied the exact base commit, the required trees and the two
correction-record blobs from the existing object store, then used
the audit-directory index for the diff. No change was made to the
shared checkout. The target path was absent at the base.

`render_md.py` and `render_md.py --check` passed. I inspected both
themes at desktop and phone widths and checked the expanded model
table. Browser measurements at 1280 and 390 CSS pixels found no page
or table overflow in either theme with the fold closed and open.
The captures are in `renders/`. There is no before screenshot for a
file that did not exist at the base.

`style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`
reported 0 failures and 0 warnings. The remaining low-priority
linguistic prompts are informational. The review attribution is a
reader-expandable disclosure, separate from the technical notes.

`git diff --check`, local application checks for the addition and
reverse application, and read-only `git apply --check` against lab
tracker HEAD `011f49d65e5fe48f748618db9f1a5baa02eb958c` all passed.
The staged patch SHA-256 is
`48ba4fbcd83984a3099fa9f8a688668ebd60d169625768b1e1a486138bafc68a`.

The plan council recommended a two-column index, explicit evidence
limits and a separate correction. Prose round 2 returned
`RESULT: clean (0 open reader points)`. Its cuts and reader notes
prompted edits to the source. Responses are recorded in both council
folders. Round 3 returned `RESULT: clean (0 open reader points)` on
the revised patch. Its reviewed input matches the delivery SHA-256.
`RESPONSES-3.md` answers the final notes. The upstream Xen `AGENTS.md`
§5.1 reference was checked at staging `28bd01fa26a3`.

No Xen build or test was rerun for this document. Findings on untested
releases are source-only. No runtime result was inferred for hardware
from an emulated run. No code, test procedure, or mail is included.

## Models used

| Step | Model |
| --- | --- |
| Read records, reconcile evidence and branches, check duplicate scope | GPT 6.2 Sol (`openai/gpt-6.2-sol`) |
| Write plan, responses, page and handoff | GPT 6.2 Sol |
| Review plan | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`; transcript `gemini/gemini-4-neon`) |
| Visual, mechanical and patch checks | GPT 6.2 Sol |
| Prose review, cut pass and reader test (rounds 2 and 3) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |
| Prior finding, verification, test and triage models | Source-specific record table in the page; no findings or tests authored here |

skills loaded: clear-human-communication, qubes-description-quality,
qubes-code-quality, qubes-submission-council, git, visual-qa,
2026-12-22T13:38:06Z. Read the `xen` and `qubes-vmm-xen` guides
before drafting. No tracker-specific local code guide exists.
