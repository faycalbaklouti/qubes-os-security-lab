1. Landing zone measures stack memory instead of the Multiboot2 information into PCR 18. The report identifies an extra level of pointer indirection and shows that removing it corrects the address passed to `extend_pcr` in a harness.

2. Anyone using a Multiboot2 bootloader for a DRTM launch through landing zone gets a PCR 18 measurement that doesn't reliably reflect the kernel and module command lines.

3. The proposed fix passes `tag` instead of `&tag` to `extend_pcr`. No PR has been submitted.

4. `tag` already points to the data to measure. Taking its address gives the location of the pointer on the stack instead.

5. I'd ask for the harness so I could reproduce the results. I'd also check that `tag` points to the start of the complete MBI at that call, and verify on SKINIT hardware that changing a command line changes PCR 18 as expected.

6. I would have skimmed these sentences because they repeat the opening explanation:
   - “`extend_pcr` receives the MBI address and `mbi_len`, so PCR 18 covers the whole Multiboot2 information.”
   - “The function receives the pointer's stack address, so PCR 18 covers `mbi_len` bytes of stack.”

7. There is no “Testing and verification” section to open. I'd follow the harness logs link because the visible results establish which address was passed, but don't show an actual TPM measurement.
