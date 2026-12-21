# Council DOCS-PROOF-X0020-20261221, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 16 cuts applied, 0 not found | - | - | 46 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOF-X0020-20261221/round-1/cut-docs.patch` (16 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Xen: a 32-bit PAE guest can make Xen read past the end of its PDPT page" WITH "A 32-bit PAE guest can make Xen read past its PDPT page"
- REPLACE "A lab test reproduced the read on the Qubes OS R4.4 hypervisor in three boots out of three." WITH "The lab reproduced the read on all three boots of the Qubes OS R4.4 hypervisor."
- REPLACE "There is no fix yet in upstream Xen or in Qubes OS R4.3 and R4.4." WITH "Upstream Xen and Qubes OS R4.3 and R4.4 remain unfixed."
- REPLACE "The test has five arms. Each one makes the same 32-bit hypercall twice and changes only one PDPT slot past the fourth between the two calls." WITH "Each of five test arms makes the same 32-bit hypercall twice, changing only one PDPT slot past the fourth."
- REPLACE "The first time the slot is empty. The second time it points, through the test's own page tables, to a value Xen rejects." WITH "The slot starts empty, then points through the test's own page tables to a value Xen rejects."
- DELETE "The result changed in every arm:"
- REPLACE "All four runs printed the same results: one run in each of three boots, and a trial run on the first boot." WITH "All four runs agreed: one per boot and a trial on the first boot."
- REPLACE "They are the lab files, with our internal run name and finding numbers taken out of the domain name, the file paths and the title line of the test. Nothing else was changed." WITH "Only the internal run name and finding numbers were removed from the domain name, file paths and test title."
- REPLACE "Nothing in Xen was instrumented, so the observation is the hypercall result." WITH "The test observed hypercall results without instrumenting Xen."
- DELETE "The read past the PDPT page then lands in a page the test owns."
- DELETE "No option is needed on Qubes OS."
- REPLACE "All were checked on 21 December 2026." WITH "Checked on 21 December 2026."
- REPLACE "No fixed build exists, so none was run." WITH "No fixed build was available to test."
- REPLACE "A fallback model took over a step when the first model refused or returned an error." WITH "Fallback models took over after refusals or errors."
- REPLACE "Checked the finding and its variants again in the R4.4 and R4.3 sources" WITH "Rechecked the finding and its variants in the R4.4 and R4.3 sources"
- REPLACE "Checked the code again in R4.4, R4.3 and upstream, corrected the triage and wrote the final fact sheet" WITH "Rechecked the R4.4, R4.3 and upstream code, corrected the triage and wrote the final fact sheet"

### Reader

1. This documents an out-of-bounds read in Xen’s handling of 32-bit PAE guests. The lab reproduced it across three Qubes OS R4.4 boots, but did not demonstrate disclosure of another guest’s memory or a host crash.

2. A qube with a malicious kernel can make Xen read beyond its top-level page table. The report says default HVM and PVH configurations on Qubes OS R4.3 and R4.4 are affected. R4.3 was checked in source only.

3. The change adds a proof page and four test logs. It describes a possible fix but doesn't change Xen.

4. The test uses guest-owned memory to demonstrate the unintended read without accessing another domain’s data. The proposed fix addresses the shared page-table walk rather than individual callers.

5. I'd check that the linked lab notes support the setup claims, particularly host memory placement and KSM state. I'd also ask why the test console identifies the guest as HVM while the configuration says PVH, and whether the remaining disposable qube names in the logs should be removed. The distinction between demonstrated behavior and possible consequences is clear.

6. I would have skimmed these sentences:

   > All four runs agreed: one per boot and a trial on the first boot.

   > Only the internal run name and finding numbers were removed from the domain name, file paths and test title.

   > Before the test, each boot started a qube, ran a command in it and shut it down.

   > The index macro has had this form since 2008, when commit `c7b0916019` moved it into `guest_pt.h`.

   > All steps ran on 21 December 2026.

   > Fallback models took over after refusals or errors.

7. There is no “Testing and verification” fold. I'd open the Boot 1 log to compare the console output with the results table and confirm what `Test result: FAILURE` means here.
