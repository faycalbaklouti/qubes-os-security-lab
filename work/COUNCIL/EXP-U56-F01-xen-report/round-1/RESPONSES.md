# RESPONSES, council EXP-U56-F01-xen-report round 1 (plan)

Author: anthropic/claude-opus-5-5. Critics with a valid answer: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon. Claude Fable 5.2 returned an empty answer (counted as not done).

All three chose option 1 (report to security@xenproject.org after independent verification). The draft that answers these points is `finding-01/mail/report.txt` (generated from `report.src.txt`); `style-check --kind mail`: 0 failures, 0 warnings (`finding-01/mail/style-check.txt`).

## New constraint found while answering

Xen's own `AGENTS.md` (root of `staging`, last changed 5a6de28c70da on 9 Dec, not in RELEASE-4.22.0) says a possible security issue goes to security@xenproject.org "first, and nowhere else", stays private until the security team says otherwise, and its details must not be passed to other models or online services (section 1 rule 1, section 5 steps 1-5). By its section 5.1 this one qualifies: any unprivileged PV guest kernel can trigger it, and other-domain disclosure can't be ruled out. This conflicts with our zero-embargo publication rule and with further council rounds. So the draft is written as a private report, the proof folder sits in `finding-01/proof-held/` instead of `proof-for-publish/`, and round 2 is not run until the user decides. Round 1 already sent the plan to three services; the draft says so.

## GPT 6.3 Astra

| Point | Outcome |
|---|---|
| B: cross-domain stated as observed | Accepted, fixed: "one vCPU of a PV guest received another vCPU's page-fault address"; across domains "By the code that can also be ... I haven't run that case." |
| B: version list beyond evidence | Accepted, fixed and extended: a release-by-release source check found the stable-4.21 backport (4.21.1 to 4.21.3). The draft separates "built and ran 4.22.0" from "read the code at the commits above"; 4.22.1 line 2578 read in the RELEASE-4.22.1 tree. |
| B: Qubes stub-domain example | Accepted, fixed: the attacker is "the kernel of any 64-bit PV guest, with one vCPU and no privileges" (Xen AGENTS.md 5.1 step 1). No Qubes reference in the mail. |
| N: first sentence | Accepted, fixed: main clause first, no identifier. |
| N: cause with Xen as subject, fewer identifiers | Accepted, fixed in the path paragraph; checker has no W11 warning. |
| N: assumption about the team's hardware | Accepted: removed from the mail. The plan now cites d9e36605ff1d ("CI: Enable FRED on the PTL runner") as evidence instead of an assumption. |
| N: disclosure status early, real permalink | Superseded by Xen AGENTS.md: the mail says "Nothing about this is public" in its own paragraph and links nothing. |
| N: table layout and labels | Accepted, fixed: three rows (stock fred=1, line swapped fred=1, stock fred=0), one column per test; the swapped-back run is one sentence. |
| N: drop the word-count aim | Accepted. |
| N: archive link for the 15 Dec reply | Rejected for now: the reply is recorded in the workspace rules (/srv/lanes/AGENTS.md section 7), I have no archive URL, and the mail doesn't cite it. |
| N: verification and disclosure belong to the process | Accepted: `VERIFIER_MODELS` placeholder, item not queued. |

## Gemini 4 Neon

| Point | Outcome |
|---|---|
| B: 4.21 backport | Accepted, fixed (as above), with 99edc6c2a0f5 and 6ad825078ee9 and the opt-in status of 4.21.x. |
| B: staging lines, 12-digit IDs | Accepted, fixed: the path is anchored at RELEASE-4.22.0 d45d5687f144; the defect line is also given at staging e1b61f9f54f7 (line 2552); all IDs 12 digits. |
| B: attacker framing, boundary, other event data, functional symptom | Accepted, fixed: unprivileged 64-bit PV guest; other PV domains "by the code"; #DB, NMI and XFD_ERR listed; the LDT-code symptom in the impact paragraph. |
| B: public status buried | Superseded by Xen AGENTS.md (private report); publication gated on the security team and the user. |
| B: tests ran as dom0; fault count wording | Accepted, fixed: "ran two XTF tests as dom0" plus the list of unprivileged hypercalls they use; "20,000 faults, 375 with vCPU1's address". |
| B: section 5.4 elements | Accepted, fixed: x86-64 only and PV32 off, full path with lines, why the context switch leaves the slot, impact limits, fred=0 workaround. |
| N: D0 issues of the plan text | Applied to the mail; checker clean. |
| N: verbatim lines in the mail | Accepted: the stock two-vCPU output is in the mail. |
| N: reproducer parameters | Accepted: setup block with the Bochs commit, configure flags, CPU model, CPU count and Xen options. |
| N: three-row table, no internal "arms" wording | Accepted. |
| N: why the one-line fix is complete | Accepted: fix paragraph says entry_from_pv() is reached only from entry_FRED_R3. |
| N: 72 columns, XSA check, credit, writer | Prose wrapped at 72; two lines stay long (the verbatim output line, and the model line, which the checker wants on one line). XSA list checked 15 Dec 06:5xZ: highest XSA-551, no FRED or ERETU entry. Credit preference left to the judge. Writer: Claude Opus 5.5, because Fable 5.2 isn't available to this lane. |

## Gemini 4 Carbon

| Point | Outcome |
|---|---|
| B: versions | Accepted, fixed (as above). |
| B: staging line numbers | Accepted, fixed (as above). |
| B: attacker per Xen threat model, impact bounds | Accepted, fixed (as above). |
| B: PROOF_URL placeholder, proof README check | Accepted: no link in the private mail; the held README passes `style-check --kind issue` with 0 failures (3 W11 warnings in the reproduction steps, where the reader must type the names). |
| N: public versus private | Superseded by Xen AGENTS.md (private). |
| N: subject, plain text, no diff, model line | Kept: `x86/fred: ...` subject without our `[kind:priority]` tag, as in the earlier Xen-list report EXP-U33-ver; the classification goes into the queue item. |
| N: first sentence | Accepted, fixed. |
| N: S6, S11, S3, W4 in the plan's second sentence | Accepted for the mail: one proposition per sentence, "can" only for what was shown. |
| N: semicolons, stacked parentheticals, referent drift | Accepted for the mail: checker clean, "physical CPU" throughout. |

## Next round

Round 2 (`--kind mail` on `report.txt` and `recipients.txt`) waits for the user's decision on the Xen AGENTS.md conflict. If the council may continue, run it from `finding-01/mail/`.
