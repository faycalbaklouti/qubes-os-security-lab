# Council FINDINGS-EXP-U35-A2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 28 cuts applied, 0 not found | - | - | 61 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 47 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U35-A2/round-1/cut-docs-prose.patch` (28 cuts applied, 0 not found in the text).

### Cuts

- DELETE "What QEMU does with the mismatch comes from reading its source."
- DELETE ", as the notes below each command say"
- REPLACE "Each command was run as written on the systems that the [check record][checks] lists." WITH "Each command ran as written on the systems in the [check record][checks]."
- REPLACE "The [fix][patch] of this audit adds 11 lines." WITH "The audit's [fix][patch] adds 11 lines."
- DELETE "The audit ran in three passes."
- REPLACE "The numbers are the ones the audit gave its findings. The table puts the security issue first." WITH "The table lists the security issue first and keeps the original finding numbers."
- REPLACE "The first pass's prototype fix was replaced by a fix that was written again and reviewed, in the form the msm and asahi renderers use." WITH "A reviewed rewrite following the msm and asahi renderers replaced the original prototype."
- DELETE "Each row names a candidate and what stops it."
- REPLACE "This is the harness tier: no guest ran, and target 2 replaces libdrm with a mock." WITH "No guest ran, and target 2 mocks libdrm."
- DELETE "All 21 run clean with the fixes and the larger mock."
- REPLACE "The fake compositor answers every message the same way. A real compositor's replies were not modelled." WITH "The fake compositor gives every message the same reply rather than modelling a real compositor."
- DELETE "This folder also records where each audited branch stood during the audit and at publication."
- REPLACE "The names searched were `virtgpu`, `vhost`, `virglrenderer`, `rutabaga`, `cross-domain` and `wl-cross`, anywhere in a package name." WITH "The search matched `virtgpu`, `vhost`, `virglrenderer`, `rutabaga`, `cross-domain` or `wl-cross` anywhere in package names."
- DELETE "It is the code that ran in these tests."
- REPLACE "These steps describe what the runs did. They weren't repeated for this page." WITH "These steps weren't rerun for this page."
- REPLACE "The copy here comes from the session record of the verification pass, where the script is stored in full." WITH "The full script was recovered from the verification session record."
- DELETE "The verification pass showed otherwise."
- REPLACE "That was found by reading the code. No run shows it." WITH "Only source inspection showed this."
- REPLACE "The first attempt of this part failed to build (`exit=127`)." WITH "The first build failed (`exit=127`)."
- REPLACE "They are the code that ran in these tests, not proposed patches." WITH "These are tested prototypes, not proposed patches."
- REPLACE "A device server built against 1.3.0 would carry them, so this page is a note for whoever packages the VirtIO-GPU device server." WITH "A VirtIO-GPU device server built against 1.3.0 would inherit both bugs."
- REPLACE "The same log runs the input on 1.3.0 with only 9368c896 applied, where it runs clean." WITH "The same log shows a clean run on 1.3.0 with only 9368c896 applied."
- DELETE "Only the two above were run."
- DELETE "`-ww` matters."
- REPLACE "The archive of the virglrenderer-devel list shows no month after September 2026." WITH "The virglrenderer-devel archive ends in September 2026."
- REPLACE "All runs are harness runs on a build host without a GPU, on 14 December 2026, with KSM on." WITH "All harness runs took place on 14 December 2026 on a build host without a GPU, with KSM on."
- REPLACE "It is the code that ran in these tests, not a proposed patch." WITH "This is a tested prototype, not a proposed patch."
- REPLACE "The patch file still carries a `Co-authored-by` trailer of a tool, which a proposed patch wouldn't." WITH "A proposed patch would omit the prototype's tool-generated `Co-authored-by` trailer."

### Reader

1. This is an audit of the VirtIO-GPU stack planned for Qubes OS. It documents one upstream virglrenderer security issue, five other bugs and a packaging concern. The planned device server hasn't shipped in Qubes OS.

2. A malicious guest with an amdgpu native context can cause virglrenderer to unmap or overwrite adjacent memory in the host's virtual machine monitor. This affects hosts with an AMD GPU, a supporting virglrenderer build and an explicitly enabled native context. The audit demonstrated both effects in a harness, without QEMU or a physical GPU. Current Qubes OS users aren't affected.

3. The change adds an advisory, audit notes and supporting evidence. It documents exposure checks, a workaround and a proposed upstream fix that rejects mismatched buffer and blob sizes. It doesn't change the software itself.

4. The size check follows the precedent of the msm and asahi renderers. Rejecting the mismatch at blob creation prevents both mapping errors. The advisory separates this finding from the other bugs because it crosses the guest-to-host boundary in an available configuration.

5. I'd check four things before merging:

   - Does the evidence support the categorical statement about QEMU exposure, given that the QEMU path was established by source inspection alone?
   - Why does the audit say the five bugs are in unreleased code when the individual pages identify affected releases of rutabaga_gfx and virglrenderer?
   - Why does finding 6 count as a non-security packaging note solely because upstream main has fixes, when the newest release still contains both memory-safety bugs?
   - Which virglrenderer revision does each result cover? The advisory names three different main commits for the audit, harness and publication checks. I'd verify that the linked records make that distinction clear.

6. I would have skipped these sentences on a first reading:

   - “The audit's fix adds 11 lines.”
   - “This audit has no account on the GitLab of the project.”
   - “The table lists the security issue first and keeps the original finding numbers.”
   - “The heads didn't move during the audit.”
   - “It ran nothing new.”
   - “The bare-metal and nested runs give the same results, and models of two families made them: the audit itself ran the nested one and its verification pass the bare-metal one.”
   - “A proposed patch would omit the prototype's tool-generated `Co-authored-by` trailer.”
   - “A fix for the project would be written and tested again.”
   - “The patch file still carries a `Co-authored-by` trailer of a tool, which a proposed patch wouldn't.”
   - “The logs are unchanged apart from these replacements: host names became "lab host", working folders of the audit became `<work>`, and the names of the audit and of its verification pass became "audit" and "verifier".”
   - “The audit notes cover the other findings.”
   - “Written with AI assistance.”

   I also skimmed the repeated model attribution paragraphs and file inventories.

7. Yes, but there's no “Testing and verification” fold in the supplied text. I'd open the linked blob-size proof first to see precisely what the mocked harness established, whether matching sizes still work, and which claims about actual VMM behavior remain untested.
