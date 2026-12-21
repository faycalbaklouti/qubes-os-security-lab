1. This documents an out-of-bounds page-table read in Xen. The lab reproduced it across three boots of Qubes OS R4.4, but didn't demonstrate access to another domain's memory or a host crash.

2. A qube kernel using 32-bit PAE paging can make Xen read beyond its four-entry page table. The report identifies Qubes OS R4.3 and R4.4 as affected, although only R4.4 was tested live.

3. It adds a proof page and four test logs. It describes a possible fix but doesn't change Xen.

4. The paired tests isolate the effect of changing an entry Xen shouldn't read. Using the test domain's own memory lets the authors demonstrate the defect without claiming a cross-domain disclosure.

5. I'd check the basis for saying every default qube is affected, the distinction between source inspection and live results, and the claim that no upstream advisory covers it. The lab notes link appears malformed, and the logs still contain disposable qube names.

6. I would have skimmed these sentences:

   > In these copies, the internal run name and finding numbers were removed from the domain name and the test title, and replaced in the file paths.

   > Nothing else changed.

   > The index macro has had this form since 2008, when commit `c7b0916019` moved it into `guest_pt.h`.

   > Fallback models took over after refusals or errors.

7. There's no section titled “Testing and verification.” I'd open the Boot 1 log to compare the reported results with the console output. The visible results table and limitations already explain what the test established.
