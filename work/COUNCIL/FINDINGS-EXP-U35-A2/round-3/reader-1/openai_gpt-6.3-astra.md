1. This documents an audit of the VirtIO-GPU stack planned for Qubes OS. It found one guest-to-host memory corruption issue in virglrenderer, five other bugs and two fixes missing from the latest release. Qubes OS doesn't ship the affected stack.

2. A malicious guest can unmap or overwrite adjacent memory in its VMM when the host uses an AMD GPU, an affected virglrenderer build and the optional amdgpu native context. The audit demonstrated both effects in a harness with mocked GPU libraries. It didn't demonstrate them in QEMU or on an actual GPU.

3. This change adds an advisory, audit notes and supporting evidence. It documents exposure checks, workarounds and a proposed upstream fix that rejects mismatched buffer and blob sizes. The other findings have separate records explaining their impact and verification.

4. The proposed fix follows the size checks already used by the msm and asahi renderers and frees the object removed from the lookup table. The advisory rates the issue medium because it requires an uncommon configuration. The other findings stay in the tracker because they're unavailable in deployed Qubes systems, limited to denial of service or already fixed upstream.

5. Before merging, I'd check four things:
   - Does the evidence support the categorical statement that no Qubes OS release is affected, given that the December 18 package check excluded `rdevel`?
   - Can the advisory distinguish an affected library from a locally patched one? The exposure proof says the diagnostic string survives the fix.
   - Can another reviewer reproduce the relevant harness results despite the missing build commands for target 2?
   - The sentence beginning “The [proof folder] contains the reviewed fix and tests” in the NULL dereference proof has malformed Markdown. Does that link render correctly?

6. I skimmed these sentences, which mostly repeat information available elsewhere:

   > This isn't a Qubes Security Bulletin, and the rating is this tracker's.

   > Nothing on this page is a Qubes Security Bulletin.

   > The heads were unchanged at all three checks on 14 December: 06:38, 09:49 and 13:44 UTC ([first](logs/heads-first.txt), [second](logs/heads-second.txt), [last](logs/heads-end-of-audit.txt)).

   > The logs are unchanged apart from these replacements: host names became "lab host", working folders of the audit became `<work>`, and the names of the audit and of its verification pass became "audit" and "verifier".

   > The [audit notes](../../docs/audits/exp-u35-2026-12-14.md) cover the other findings.

   > Written with AI assistance.

7. Yes. I'd want to distinguish the demonstrated memory corruption from the conclusions drawn from QEMU source review and check that legitimate buffer sizes still work after the fix. There is no collapsed “Testing and verification” section in the supplied text, so I'd follow the advisory's evidence and proof links instead.
