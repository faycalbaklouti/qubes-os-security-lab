1. This is an audit of Qubes OS documentation and community guides. Its main finding is that `sys-gui` can retain administrative rights after the user restricts or removes it. The remaining findings cover misleading instructions, unexpected configuration changes and incorrect assumptions about what the guides protect against.

2. Users who lower their GUI domain's permissions can unknowingly leave it able to create qubes and change global settings in dom0. Users who remove it can leave those rights available to a later qube with the same name. Other readers risk assigning the wrong PCI device, losing kernel hardening settings, leaving service qubes on outdated software or following instructions that fail.

3. It adds an advisory, an audit report and supporting evidence for ten findings. It documents a tested Salt fix for permission changes, a separate workaround for removal, five documentation patches and suggested corrections to community guides. The changes shown here don't themselves install the Salt fix.

4. Salt owns the policy entries, so correcting the formula makes subsequent runs remove obsolete permissions. That doesn't cover manually recreating a removed qube, which is why the removal case needs separate treatment. The non-security documentation corrections stay in the tracker because maintainers asked to prioritize problems users have reported.

5. Before merging, I'd check:

   - Does the linked Salt fix cover every permission transition the advisory claims? The instructions about disabling the pillar top and reapplying the state with it enabled need clarification.
   - Is there a separate upstream report planned for the removal case? The existing PR explicitly leaves it unresolved.
   - Do the linked scripts, logs and five published patches exist at the referenced paths? They aren't in this diff.
   - Does the kernel evidence establish that AppArmor and SELinux protection was actually lost, or only that dom0's requested command-line options were absent?
   - Does the Firefox test establish the claimed privilege level, or only that JavaScript executed and created a file?
   - Can the suggested Kali correction and the USB instructions for multiple identical controllers be verified? The recorded tests don't cover those cases.

6. I skimmed these sentences, particularly where they recur across the proof pages:

   - “The rest of the labs:”
   - “Of ranks 11 to 30, an earlier pass had read seven, and five network guides are in the forum NetVM guides audit.”
   - “This pass read the other eight, and rank 31, which was rank 30 the day before.”
   - “The excerpt omits two unrelated sections: model counts from the finder's transcript and a style check of an unsent draft.”
   - “Except for two logs, each script shares its log's name with a `.sh` extension.”
   - “The patch applies to qubes-doc `43dfee9c` and builds without new warnings ([sphinx-check.log](../QubesOS__qubes-doc__recipes-that-held/sphinx-check.log)).”
   - “It stayed in the tracker because the documentation error has no security impact.”
   - “KSM was on at the host, and nothing here depends on timing or memory.”
   - “KSM was on at the host of both systems, and nothing here depends on timing or memory.”
   - “Nothing here depends on timing or memory.”
   - “Test qube names and work paths were replaced with neutral ones, such as `test-...` and `<workdir>`.”
   - “Nothing else was changed.”
   - “The guide was read on 14 December 2026, when it was rank 18 of the forum's guides by views (14,086 views).”
   - “Its first post was last edited on 22 January 2023.”
   - “The guide was read on 14 December 2026, when it was rank 17 of the forum's guides by views (15,242 views).”
   - “Its first post was last edited on 15 August 2023.”
   - “The guide was then rank 27 of the forum's guides by views (12,000 views).”
   - “Its first post was last edited on 19 September 2026.”
   - “Models used: finding and patch by Claude Opus 5.5, verification by Gemini 4 Neon, text by Claude Opus 5.5, review of the text by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. Yes, if it were present. I'd want to see the before-and-after results for the Salt fix and confirm which cases remain unresolved. There is no “Testing and verification” fold in the supplied text. The evidence is spread across the advisory, audit notes and individual proof pages.
