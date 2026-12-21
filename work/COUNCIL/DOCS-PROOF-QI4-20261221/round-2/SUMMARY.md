# Council DOCS-PROOF-QI4-20261221, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 39 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOF-QI4-20261221/round-2/cut-docs.patch` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This crashed the whole host on upstream Xen in testing." WITH "The test crashed the whole host on upstream Xen."
- DELETE " or `sys-usb-dm`"
- REPLACE "The test showed a crash, not that initial compromise or code execution in Xen." WITH "The test showed neither the initial compromise nor code execution in Xen."
- REPLACE "It keeps the bug below the bar for a Qubes security bulletin until a live run on bare-metal Qubes OS with an IOMMU shows it." WITH "It rules out a Qubes security bulletin pending reproduction on bare-metal Qubes OS with an IOMMU."
- DELETE " The guest then signalled two EOIs."
- REPLACE "In these lines `d_dm` is the test domain and `d_hvm` is the guest, which Xen's own messages call `d1`." WITH "`d_dm` is the test domain. Xen calls the guest (`d_hvm`) `d1`."
- REPLACE "With the patch, lines 460 to 465: Xen refuses the bind with `-22`, and the guest completes both EOIs." WITH "Patched, lines 460 to 465:"
- REPLACE "Upstream Xen ran in a QEMU virtual machine on a Linux KVM host, not on Qubes OS." WITH "Upstream Xen ran in a QEMU VM on Linux KVM, not Qubes OS."
- REPLACE "For Qubes OS R4.3 and R4.4, the audit only read the code and checked the layout of `struct hvm_irq`." WITH "Qubes OS R4.3 and R4.4 checks covered only the source and `struct hvm_irq` layout."
- REPLACE "The second review in the table below checked its bound in a harness against all 65,536 device and INTx pairs, and exactly the 128 valid pairs pass." WITH "The second review tested all 65,536 device and INTx pairs in a harness. Only the 128 valid pairs passed."
- REPLACE "The test also didn't try to turn the bit clears into more than the crash." WITH "The test attempted nothing beyond a crash."
- DELETE "## Steps and models"

### Reader

1. This is a proof page for a Xen bug that lets a compromised stub domain corrupt hypervisor memory. It documents a host crash on upstream Xen and shows that the reference patch prevented it. The Qubes OS assessment rests on source and structure layout checks, not a live reproduction.

2. An attacker who has already compromised QEMU in the stub domain of an HVM qube with a passed-through PCI device could corrupt Xen memory. The demonstrated consequence was a host crash, not code execution in Xen.

3. The change adds a README documenting the finding, test results, reference patches, affected versions and remaining gaps. It doesn't change Xen itself.

4. The reference patch rejects invalid interrupt bindings before Xen stores them. It enforces the bounds that Xen already asserts in debug builds but doesn't enforce in release builds.

5. I'd check why the hardware domain is exempt, whether valid interrupts still work with a real passed-through device, and whether the evidence supports the stated Qubes OS exposure. I'd also check that the advisory and this page agree about what remains unproven.

6. I would have skimmed these sentences:

   - “Each build booted once.”
   - “Qubes OS ships release builds.”
   - “The test used neither Qubes OS, a real PV stub domain running QEMU, nor a hardware IOMMU.”
   - “The test attempted nothing beyond a crash.”
   - “Written with AI assistance: AI models did every step in the table above, Claude Opus 5.5 wrote this page and GPT 6.3 Astra reviewed it, and no person checked it by hand.”

7. There is no “Testing and verification” fold. I'd open “Trace 48: unpatched and patched excerpts” to check the actual failure and patched result against the table. The visible test setup already tells me where the evidence stops.
