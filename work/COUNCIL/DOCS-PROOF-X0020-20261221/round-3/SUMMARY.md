# Council DOCS-PROOF-X0020-20261221, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 44 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOF-X0020-20261221/round-3/cut-docs.patch` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The lab reproduced the read on all three boots of the Qubes OS R4.4 hypervisor." WITH "The read occurred on all three Qubes OS R4.4 boots."
- REPLACE "The test put one of its own pages after the PDPT page, so it showed neither a read of memory that another qube or Xen owns nor a host crash." WITH "The test owned the next page, so it showed neither a read of another qube's or Xen's memory nor a host crash."
- REPLACE "In these copies, the internal run name and finding numbers were removed from the domain name and the test title, and replaced in the file paths. Nothing else changed." WITH "The only edits removed the internal run name and finding numbers from the domain name and test title and replaced them in file paths."
- REPLACE "The test didn't put a page that another domain or Xen owns after the PDPT page, and it didn't leave a hole in the Xen direct map there." WITH "The test used neither a page owned by another domain or Xen nor a hole in the Xen direct map after the PDPT page."
- REPLACE "The other ways into the walk are known from the source only." WITH "The other paths are known from source only."
- REPLACE "Checked the code again and judged the security grounds and the priority. A separate review checked the triage" WITH "Rechecked the code and judged the security grounds and priority. A separate review checked the triage"
- REPLACE "Written from the fact sheet, the lab notes and the logs, with the upstream state checked again" WITH "Written from the fact sheet, lab notes and logs. Rechecked upstream status"

### Reader

1. This documents an out-of-bounds page-table read in Xen that an unprivileged guest kernel can trigger. The test reproduced it on three Qubes OS R4.4 boots, using memory owned by the test guest.

2. Xen can read eight bytes beyond the page containing a guest's top-level page table without checking who owns the adjacent page. The report says this affects default HVM and PVH qubes on R4.3 and R4.4. It doesn't demonstrate disclosure of another qube's memory or a host crash.

3. The change adds a proof README and four test logs. It describes a possible fix but doesn't change Xen.

4. The paired tests isolate the effect of changing an entry Xen should never read. The proposed fix addresses the shared page-table index rather than individual callers.

5. I'd check that the linked lab notes establish physical page adjacency and that the evidence supports the claim about every default qube. I'd also check the upstream fix status before merging, especially since R4.3 was assessed from source only.

6. I would have skimmed these sentences:

   - “The only edits removed the internal run name and finding numbers from the domain name and test title and replaced them in file paths.”
   - “The index macro has had this form since 2008, when commit `c7b0916019` moved it into `guest_pt.h`.”
   - “So it showed neither a read of foreign memory nor a Xen fault, and neither can be ruled out.”
   - “Fallback models took over after refusals or errors.”

7. There isn't a fold titled “Testing and verification.” I'd open the boot log fold to compare the reported results with the console output. The visible results table already explains what the test establishes.
