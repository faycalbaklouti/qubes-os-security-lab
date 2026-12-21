# XEN-WAVE-TRIAGE-B2-CL-20261221: summary

I judged the B2 triage of three lab-reproduced Xen leads against the code and the records.

X44-0020-01 and V-002-01 stay merged as `sec:mid`, with a bug report to the Xen security team and a Qubes issue.

X44-0011-02 changes from `bug:mid` with a Qubes issue to `bug:low` with a tracker note. It is a denial of service found by code analysis, it needs a compromised stub domain first, and the user stopped non-security submissions on 14 Dec.

Every correction in the Gemini review checks out against the code and is applied. I fixed some more lines myself, and both final fact sheets mark every changed line `[corrected]`.

Nothing was posted, mailed or queued.

## Decisions

| Lead | Decision | kind:priority | Xen security policy | Route | Final facts |
|---|---|---|---|---|---|
| X44-0011-02 | changed | bug:low (was bug:mid) | no, for the shown stub-domain path | tracker-note (was qubes-issue) | FACTS-X44-0011-02.final.md |
| X44-0020-01 | agree | sec:mid | yes | xen-security + qubes-issue, mail first | FACTS-X44-0020-01.final.md |
| V-002-01 | agree | sec:mid | yes | merged into X44-0020-01 | FACTS-X44-0020-01.final.md |

The reasoning per lead and per review point is in FINAL.md.

## What changed against the triage

- X44-0011-02 route: qubes-issue became a tracker note. The user stopped non-security submissions on 14 Dec, the Xen wave plan sends non-security findings to tracker notes, and marmarek asked on qubes-devel for code-analysis-only bugs to stay in our tracker.
- X44-0011-02 priority: mid became low. The shown path needs a compromised stub domain, the effect is denial of service for new MSI setups until reboot, and the fix exists upstream.
- The applied review corrections:
  - The slot-19 threshold is a PDPT offset of 0xf80, not 0xf70.
  - The highest XENMEM_exchange address is 0x4fffffff7, not 0x4fffffbff.
  - In r43, `PHYSDEVOP_map_pirq` is physdev.c 291-335, and in r44 it is 317-361.
  - In r43, `l3_table_offset` is page.h 211-212.
  - The reserved mask has 18 fixed bits, not 19.
  - The added sibling is X44-0116-08, and the related lead is V-002B-01.
  - r43 line numbers are added for hypercall.c, vmx.c, svm.c, setup.c and `free_domain_pirqs()`.
  - XSA-550 is described from its commit.
  - The QEMU file names are fixed.
  - The step-3 counts are added.
  - The model tables are rebuilt from transcripts.
- Further fixes of mine:
  - The read target is "the next page in Xen's direct map", because of pdx compression.
  - "Walk cache" is now "emulation read cache".
  - The dom0 effect is marked as derived from code, not shown.
  - The xen-devel claims I did not re-read are dropped.
  - The fix direction no longer asks to check L1 and L2, which are correct.
  - The numbered reproduction lists are replaced by the test design and its expected output, as the brief asks.
  - Added: stable-4.20 and 4.21 are affected too, the alias dates from 2008 (c7b0916019), and the backport needs only a context fix.

## How it was checked

- I read every cited function in r44 and r43 and compared their bodies.
- I fetched today's upstream heads into a 1.2 MB scratch repo that borrows objects from the local xen.git copy: staging and master 4d908c5ec815, stable-4.22 59e7e3917930, stable-4.19 f671f965a517. These match the triage's heads. On them I checked:
  - the fix 3b5ad9efd286: only on staging and master, in no release tag;
  - every cited line;
  - upstream `AGENTS.md` section 5.1 and `SUPPORT.md`.
- I also read QubesOS/xen dev-qubes, the qubes-vmm-xen queues and qubes-core-admin `xen.xml`.
- I read the LAB.md verdict lines, versions, KSM state and the list of log files. I did not read the raw logs or scripts.
- I read the lead and verifier records, and the sibling verdict lines in XV-007, XV-011, XV-013 and XV-016.
- I checked again for duplicates of ours in the tracker, docs/submissions.md and JUDGE-QUEUE. There are none.
- I counted the models from each lane's transcript.

## Models used

This lane's transcript has 60 assistant messages so far (10:34 UTC), all on Claude Opus 5.5 (`anthropic/claude-opus-5-5`, max). No refusal or fallback happened. Every step below ran on that model.

| Step | Model |
|---|---|
| Reading skills, rules and inputs | Claude Opus 5.5 |
| Code checks in r44, r43, upstream heads, dev-qubes and qubes-vmm-xen; Xen policy files | Claude Opus 5.5 |
| Duplicate check and transcript model counts | Claude Opus 5.5 |
| Judgement of kind, priority, Xen policy and route | Claude Opus 5.5 |
| FACTS-X44-0011-02.final.md, FACTS-X44-0020-01.final.md, FINAL.tsv, FINAL.md, SUMMARY.md, NOTES.md, STATUS | Claude Opus 5.5 |

Models of the upstream lanes, from their transcripts (assistant messages per model):

| Lane | Models |
|---|---|
| XF44-0011 (finder) | Gemini 4 Neon 43 |
| XF44-0020 (finder) | Gemini 4 Neon 38 |
| XV-002 (verifier) | Claude Opus 5.5 56, then Gemini 4 Neon 57, then Gemini 4 Carbon 8. Claude verified X44-0011-02. Gemini 4 Neon saved X44-0020-01's verdict and ran the variant search that found V-002-01. Gemini 4 Carbon wrote VERIFY.md and VARIANTS.md. |
| XV-002B (second verifier) | Claude Opus 5.5 127 |
| XL-003 (lab) | Claude Opus 5.5 71, with Gemini 4 Neon 9 and Gemini 4 Carbon 6 in messages 20-39, which read inputs and planned. Claude wrote the tests and scripts, ran the boots and wrote LAB.md. |
| XEN-WAVE-TRIAGE-B2-20261221 (triage) | Claude Opus 5.5 22 for setup, then Gemini 4 Neon 21 for the real work |
| XEN-WAVE-TRIAGE-B2-REV-20261221 (review) | Gemini 4 Neon 29 |

## Style check

I ran `style-check --kind issue --repo QubesOS/qubes-issues` on both final fact sheets (`--sec` on X44-0020-01) and on FINAL.md. These are internal records, not texts to post, so the results are information for the writer lanes.

| File | Failures | Warnings |
|---|---|---|
| FACTS-X44-0020-01.final.md | 36 | 37 |
| FACTS-X44-0011-02.final.md | 30 | 24 |
| FINAL.md | 36 | 10 |

Every FAIL is a rule for public posts:

- The disclosure trailer is missing.
- Model names appear outside it, in the model tables, which the brief asks for.
- Lane and run IDs, host names and internal paths appear.
- The words "nested lab" appear. They are the evidence-tier string the brief requires. Public texts must describe the environment the way D2.5 allows.
- The headings aren't the qubes-issues template headings.
- The X44-0020-01 sheet doesn't open with the security grounds. The writer must put its "Security grounds" section first in the mail and the issue.

The WARNs, by rule:

- S6 semicolon (11, 9, 2): the semicolons sit in `[corrected]` notes and per-tree line lists. Public texts must split those sentences.
- S11 parenthetical (11, 6, 4): per-tree line numbers in parentheses. Kept, because they are needed for checking.
- W11 identifier density (10, 5, 2): function and file names are needed to find the code. Public texts must name the behaviour in words first.
- S6 long sentence (4, 4, 2): the mechanism sentences in the trigger and fix sections. Writers should split them.
- W12 possessive (1, in the X44-0020-01 sheet): it is in an internal line. Writers should avoid it in the public text.

## Hosts and footprint

- aws2: read the trees and transcripts. Local scratch under `/srv/lanes/XEN-WAVE-TRIAGE-B2-CL-20261221/` held the input copies, the scratch git repo and two counting scripts. I deleted the input copies and the scratch repo after the copy to aws.
- aws: read the inputs, the tracker and the repos. I wrote only `R/XEN-WAVE-TRIAGE-B2-CL-20261221/`.
- I started no subagents and posted nothing, on Matrix or anywhere else. I made no queue items and edited no repository.

## Open items for the orchestrator

- Brief a Claude writer lane for the X44-0020-01 + V-002-01 mail and Qubes issue. Use FACTS-X44-0020-01.final.md only, with the council and style-check, and build the proof folder from `R/XL-003/`, scrubbed.
- Brief a Claude writer lane for the X44-0011-02 tracker note, from FACTS-X44-0011-02.final.md.
- Optional lab work:
  - X44-0011-02: the guest-only path through QEMU. If it is shown, triage the lead again for Xen security, as a stable backport of the public fix.
  - X44-0020-01: a foreign-frame check. It isn't needed for the report.
