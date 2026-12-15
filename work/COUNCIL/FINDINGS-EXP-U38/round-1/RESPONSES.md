# Round 1 (plan) responses, FINDINGS-EXP-U38

Author of the plan: Claude Fable 5.2. Responses written after a context compaction by Claude Opus 5.5 (retry-engine fallback after Fable failed, not a decline), checked against the pages as they now stand in the clone (base 079664bf).

Outcome codes: A = accepted and done, P = partly accepted, R = rejected with reason.

## openai_gpt-6.3-astra

| # | Point | Outcome |
|---|---|---|
| B1 | Decision 1: choose folder 02; keep kind apart from placement (D4.1a) | A. Advisory is `advisories/02-outside-threat-model-worth-fixing/68-MEDIUM-...`. A notice under the lead says why it is not in folder 01 (one of the two hostile reviews missing). Kind stays `sec:mid`; the grounds table names attacker, control, boundary, precondition, shown and not shown. |
| B2 | Decision 3: leave the test patch out, but separate the test build from fix verification | A. The proof README names the test build (`4.3.25-1.1.u38v`, tag v4.3.25-1 with the description passed through `html.escape()`), says no checksum was recorded, that it can't be rebuilt byte for byte and that it says nothing about the fix. Since round 1 the fix has its own published proof (tracker 8362b48d); the advisory, the proof README and the audit page link it. |
| B3 | Decision 5: scrub more, keep recorded digests as history, regenerate checksums, document substitutions without originals | P. Hosts and qubes became role names (`host-a`, `host-b`, `kvm-host`, `build-host`, `test-updatevm`, `other-qube-1..4`, `other-disp-1/2`), `/root/e2e/...` became `/root/audit`, `EXP-Unn` became `Unn` (230 lines in 21 files). Each README has a table of what was replaced, without the originals. Logged `sha256sum` lines that predate the renames are kept and named as such; `SHA256SUMS` lists the published files. All eight captures were looked at: they show only `[dom0] Qubes Template Manager`, the date, `user`, template names and the `u38v-*` entries the README explains. Rejected part: the file name `docs/audits/exp-u38-2026-12-14.md` is set by the brief; the page says that U38 is the ID of the audit. |
| B4 | Decision 8: a third page (U5 row of the coverage page) also conflicts; coordinate the corrections | P. The audit page section "Older pages that this audit changes" names all three pages (advisory 36, row 36 of the unsent list, U5 row of the coverage page) and limits the U5 statement to the desktop paths U5 covered. The advisory names advisory 36 and row 36 in its first lines. Editing those pages and the indexes: R, the brief forbids edits to README.md, advisories/README.md and other index pages ("the documentation lanes add the links"); SUMMARY.md hands the three pointers to them. |
| N1 | Four proof folders; link the existing Pango records; label the refuted claim at its opening | A. Four folders. The Pango README now links the proofs of qubes-issues#11384 and qubes-desktop-linux-manager#366. The OpenSSL folder title starts with "Refuted:". |
| N2 | Put corrected conclusions beside the data links | A. The data README has "Rows that verification overturned" with each row and its correction; the audit page has "Corrections from verification". |
| N3 | User action before the evidence; one captioned full-screen pair; say whether the workaround was tested | A. "What to do" follows the lead. One before/after pair with captions; the other six captures are linked. The page says the CLI output was not captured in a run of its own and that the workaround rests on the runs and on code reading; it now also says that qvm-template reads the answer through qrexec with escape characters filtered (`qrexec_popen(..., filter_esc=True)` in qubes-core-admin-client 1fa992e). |
| N4 | Lead with the user effect, versions later | A. Lead: "A compromised UpdateVM can crash the Qubes Template Manager in dom0 ...". Versions sit in the evidence and environment sections. |
| N5 | Say plainly that code execution was not attempted; the restore error box never appeared live in the audit | A. "Code execution in dom0 was not attempted. It cannot be ruled out, because ..."; the proof README says the bare-metal run opened the restore window and the error box never appeared, and that the fix test covers those windows. |
| N6 | EOL vs Qubes support; 1799 records vs 893 packages; cite the lifecycle source and inventory date | A. Fedora EOL page linked on the advisory and the audit page; the audit page says Qubes OS itself is supported and quotes its EOL note; 893 source packages, 82 with qube data, 1799 records for 55 of them; inventory date 14 December 2026. |
| N7 | "Paths checked without a confirmed finding"; findings before methods; KSM per run; OpenSSL correction limited to the call; descriptive file name | A, except the file name (R, set by the brief). The heading is "Paths checked without a confirmed finding" with "A path without a finding is not proof that none exists". |
| N8 | Keep #1919 as a plain reference and run the index check over the tree | A. Plain `QubesOS/qubes-issues#1919`. `check_index.py` is run with the new files added (`git add -N`); result in SUMMARY.md. |
| N9 | Add publication checks (index, D6, secret scan, LFS, renders) | A. All run; results in SUMMARY.md. LFS: docs.patch carries the PNG data as a git binary patch made with the LFS filter off, so the publisher's `git add` stores them in LFS by `.gitattributes`. |

## anthropic_claude-opus-5-5

| # | Point | Outcome |
|---|---|---|
| B1 | Choose folder 02; add a sentence that a folder-01 page follows after a Fable hostile review | P. Folder 02, with the notice saying why. No promise of a follow-up page: that decision belongs to the orchestrator, not to this lane. |
| B2 | Say in the new page that it replaces the verdict of advisory 36 and not-sent row 36 | A. Second paragraph of the advisory. Editing advisory 36 itself: R by the brief (see GPT B4); SUMMARY.md hands it on. |
| N1 | Publish the arm-2 patch under `test-build/` | R. The user rule of 14 Dec keeps code a Gemini model wrote out of anything published as a patch. The fix now has its own patch and proof, which answers how to check a fixed build. |
| N2 | A priority judge should set MEDIUM before the file name is fixed | P. `sec:mid` follows the verifier and the judge-approved fix item; this lane can't start a judge. SUMMARY.md flags it for the orchestrator. |
| N3 | Grounds cover the Template Manager only; backup and restore with its own attacker | A. Own section "Backup and restore windows" with attacker (a compromised qube that stores backups) and precondition; it cites the live result of the fix test in a virtual machine and keeps the four grounds on the Template Manager. |
| N4 | Under-KVM wording | A. "The installed Template class then built the description, and a Qt label showed it without a screen ... The window itself was not started in this run." |
| N5 | PDF wording | A. PDFium rows rest on source comparison; "No PDFium bug was triggered. Only a harmless PDF was decoded." |
| N6 | Pango bare-metal run as root from a script; stack-smashing line only in container logs | A. Pango README, "What the logs don't show". |
| N7 | Published data files still carry overturned claims | A. Overturned rows listed with corrections in the data README. The finder's prose reports with those claims are not published. |
| N8 | Scrub lab paths, regenerate SHA256SUMS, list substitutions, look at the PNGs | A. See GPT B3. |
| N9 | Show the decoded/escaped SVG pair | A. |
| N10 | "not attempted; cannot be ruled out" | A. |
| N11 | Run `qvm-template` once before recommending it | R for now: every lab dom0 was unreachable during this lane (a watcher waited for one until its deadline). The page states the evidence level; code reading confirms the escape filter. Listed as open in SUMMARY.md. |
| N12 | Link #1919 unless a named check fails | R. `check_index.py` (verification/maintainer-triage) has a fixed expected set without 1919, as GPT and Gemini point out; the plain reference keeps it green. |
| N13 | Wording to avoid | A. No "images drawn", CVE IDs and fixing versions named, no noun stack. |
| N14 | Say that U38 is the ID | A. |

## ai-gateway_gemini_gemini-4-neon

| # | Point | Outcome |
|---|---|---|
| B1 | Scrub leftovers, broken checksum manifest, doubled host phrase | A. All `e2e-*` and `dispNNNN` names mapped, `/root/e2e/...` mapped; `u38v` kept on purpose (it is on screen) and explained. The collection manifest that names unpublished files is not published; the README quotes its one line for the bare-metal list, whose digest the published file still has. Host token `host-b` avoids the doubled phrase. |
| B2 | Folder 01 gate; bound the backup/restore scope | A. Folder 02; see Opus N3. |
| B3 | Arm 2 is not reproducible; driver script not kept; coordinate with the PR lane | A. Labelled test build, manual steps given, driver script stated as not kept, advisory-36 patch distinguished. The fix proof the PR lane published is linked; no file is shared between the two folders (checked by sha256). |
| B4 | Third OpenSSL row CVE-2026-35189; non-stock packages on the inventory machine; both swapped Pango rows | A. OpenSSL README "What this does not cover"; data README inventory paragraph and audit page limits; overturned-rows table names both Pango rows. |
| B5 | Planned names and wording fail style-check | A. Logs renamed `template-manager-run-N`, no "nested lab", KSM mentions carry the timing note, model names only in the Models line. style-check: 0 failures on all six pages. |
| N1 | Pango folder carries a Template Manager log; point to the zenity lines; link related proofs | A, except the link to `audit/tcb/historical-qsb-gap-components.md` (R: it doesn't help a reader check this claim). |
| N2 | Non-QSB notice, factual severity, workaround scope, one pair, binary diff and LFS | A. |
| N3 | `docs/audits/` links, EXP- out of prose, "not proof of absence" caveat | A. `render_md.py --check`: 0 errors on all six pages. |
| N4 | Back-link to advisory 36 | A. |
| N5 | D0 issues in PLAN.md must not reach the pages | A. style-check clean; no `'s` possessive on any of the six pages. |
