1. This is an audit of Qubes OS documentation and community guides. It reports ten findings, including one security issue: the GUI domain retains administrative rights after the user reduces its permissions or removes it. The other findings concern incorrect instructions, unexpected behaviour and overstated protections.

2. Users who set up `sys-gui` with the default permissions and later switch to read-only can still have a GUI domain capable of creating qubes and changing global properties in dom0. Removing the GUI domain as documented also leaves those rights available to a new qube with the same name. Other users following the audited instructions can assign the wrong PCI device, leave service qubes running outdated software or lose kernel options they expected to keep.

3. This change adds an advisory, audit notes and supporting test records. It documents how to check for and remove stale permissions, links the separate Salt fix and records five tested documentation patches. It doesn't itself change Qubes OS or its official documentation.

4. The Salt formula creates the stale permissions, so correcting it addresses the cause rather than asking users to clean up after every permission change. The separate removal problem remains unresolved because creating a qube manually doesn't run the formula. The non-security findings stay in the tracker because maintainers asked contributors to prioritise problems users have reported.

5. I'd check three things before merging:
   - Do all the linked logs, scripts and patches exist in the resulting tree? In particular, the advisory's 15-check result depends on a separate proof page.
   - Does the evidence support “Every Admin API call from a later qube with that name was then refused,” or only the calls exercised in the tests?
   - Why hasn't the removal problem been reported upstream alongside the permission downgrade? It survives the proposed fix and has been reproduced independently.

6. I would have skimmed these sentences, particularly where they repeat information from the advisory or earlier proof pages:

   > The boundary is the Admin API policy in dom0, which the user restricted in pillar.

   > The precondition is the opt-in GUI domain, set up with the shipped pillar and then lowered to `ro`, or with the pillar key removed.

   > The verifier narrowed one Salt finding.

   > Three forum guides also have problems.

   > The other pages and guides held within the [tested scope][held].

   > This pass read the other eight, and rank 31, which was rank 30 the day before.

   > The excerpt omits two unrelated sections: model counts from the finder's transcript and a style check of an unsent draft.

   > The proposed documentation change is unpublished because the fix went into the Salt formula instead.

   > Each patch applies to qubes-doc `43dfee9c` and builds without new warnings.

   > It stayed in the tracker because the documentation error has no security impact.

   > Nothing here depends on timing or memory.

   > Nothing else was changed.

   > Written with AI assistance.

   I also skimmed the repeated model credits and virtual machine boot identifiers after the first occurrence.

7. Yes, to check the evidence for the permission downgrade and the remaining removal problem. There is no section titled “Testing and verification” in the supplied text, though. I'd follow the advisory's two test-record links instead.
