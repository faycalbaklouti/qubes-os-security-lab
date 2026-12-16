# Council RESUBMIT-V3-ISSUES-other-5-landing-zone-78, round 2 (prose, TrenchBoot/landing-zone), author Claude Fable 5.1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 32 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 18 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-5-landing-zone-78/round-2/cut-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "On a Multiboot2 boot, the PCR 18 measurement leaves out the Multiboot2 information, which carries the kernel and module command lines." WITH "PCR 18 omits the Multiboot2 information, including the kernel and module command lines."
- REPLACE "Landing zone extends PCR 18 with bytes from its own stack instead, so the PCR value doesn't reflect the command lines and changes with whatever the stack holds." WITH "The PCR value depends on stack contents instead of the command lines."
- REPLACE "The fix is `&tag` -> `tag` on that line." WITH "Replace `&tag` with `tag`."
- REPLACE "The source line is the check anyone can do:" WITH "To check the source:"
- REPLACE "I also ran the built `lz_header.bin` under a harness that records the address and length passed to `extend_pcr` for PCR 18. The harness source isn't published." WITH "I ran `lz_header.bin` with an unpublished harness that records the address and length passed to `extend_pcr` for PCR 18."
- DELETE "Its results are below."
- REPLACE "The function receives the address of the stack slot that holds the pointer, so PCR 18 covers that many bytes of stack." WITH "The function receives the pointer's stack address, so PCR 18 covers `mbi_len` bytes of stack."

### Reader

1. Landing zone measures stack memory instead of the Multiboot2 information into PCR 18. The report identifies an extra level of pointer indirection and shows that removing it corrects the address passed to `extend_pcr` in a harness.

2. Anyone using a Multiboot2 bootloader for a DRTM launch through landing zone gets a PCR 18 measurement that doesn't reliably reflect the kernel and module command lines.

3. The proposed fix passes `tag` instead of `&tag` to `extend_pcr`. No PR has been submitted.

4. `tag` already points to the data to measure. Taking its address gives the location of the pointer on the stack instead.

5. I'd ask for the harness so I could reproduce the results. I'd also check that `tag` points to the start of the complete MBI at that call, and verify on SKINIT hardware that changing a command line changes PCR 18 as expected.

6. I would have skimmed these sentences because they repeat the opening explanation:
   - “`extend_pcr` receives the MBI address and `mbi_len`, so PCR 18 covers the whole Multiboot2 information.”
   - “The function receives the pointer's stack address, so PCR 18 covers `mbi_len` bytes of stack.”

7. There is no “Testing and verification” section to open. I'd follow the harness logs link because the visible results establish which address was passed, but don't show an actual TPM measurement.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-5-landing-zone-78/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. The landing zone hashes bytes from the stack instead of the Multiboot2 information. PCR 18 therefore reflects the wrong data.

2. The measurement is wrong for boots that use Multiboot2. The effect on users is not stated.

3. Not stated.

4. Not stated.

5. I'd check which bytes the landing zone passes to the hash function and whether the resulting PCR 18 value matches an independently calculated measurement.

6. None.

7. Yes. I'd want to see the expected and actual measurements before and after the fix. No testing section is visible here.
