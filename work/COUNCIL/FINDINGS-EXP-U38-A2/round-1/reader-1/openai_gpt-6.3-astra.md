1. The audit checks whether qubes can reach third-party code in dom0 that no longer receives Fedora security fixes. It found that the Template Manager and backup tools decode images supplied by other qubes, and that two existing markup bugs can trigger crashes in Pango.

2. On Qubes OS 4.3.2, a compromised UpdateVM or backup qube can make dom0 process images with vulnerable Qt decoders when a user selects a template or encounters an operation error. The Template Manager crashed on bare metal. Code execution wasn't demonstrated. The separate Pango finding concerns crashes in the Devices widget and file-copy error dialog.

3. The change adds an advisory, audit notes and two proof pages, and links the new advisory from Advisory 36. It documents a proposed fix that treats qube-supplied text as plain text in seven places. The upstream PR was closed without merging.

4. Treating the input as plain text removes the reason to invoke image decoders in the first place. It covers several known decoder bugs at once without relying on Fedora to update the affected libraries.

5. Before merging, I'd ask:

   - Why does the audit proof say only one path reaches unfixed code when the audit notes identify two?
   - Does Advisory 36's existing “Fixed” wording imply that users already have protection against the image-decoding issue?
   - Which results establish that the submitted backport prevents the crash, as distinct from the draft that underwent the bare-metal crash test?
   - Does the `sec:mid` classification rest on the demonstrated exposure of vulnerable decoders, or on an effect beyond denial of service? The distinction matters given the Pango classification.
   - Can the command-line workaround be tested before recommending it to users?

6. I skimmed or would have skipped these sentences because they repeat information already given or describe the audit process rather than the result:

   > Qt decodes SVG with `libqsvg.so` and PDF with `libqpdf.so`.

   > These pages use the independent second run's results where the two runs disagree.

   > The first run swapped the two upstream commits.

   > The fix covers seven places.

   > See the [corrected audit tables][audit].

   > Nothing here measures time or memory, so KSM doesn't affect the results.

   > Nothing in this audit measures time or memory, so KSM doesn't affect the results.

   > The tables include two corrections from an independent second run.

   > The bare-metal log includes a shorter Template Manager run from that session.

   > The [audit folder][audit] has the full run.

7. Yes. I'd want to distinguish the crash test on the draft from the tests on the submitted fix, and see which results came from actual applications rather than individual widgets. There is no collapsed “Testing and verification” section in the supplied text; the evidence is already visible across the proof pages.
