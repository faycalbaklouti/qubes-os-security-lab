1. This is an audit of Qubes OS 4.3.2 documentation and community guides. It reports one security finding, five documentation errors, a conditional USB policy reset and three problems with forum guides. The main finding is that lowering or removing a GUI domain's permissions can leave its old administrative rights in place.

2. Users who set up a GUI domain with the default permissions and later restrict them can get a successful Salt run without the restriction taking effect. A compromised GUI domain can still create qubes and change global settings. Users who remove the GUI domain as documented can also leave those rights available to a later qube with the same name.

3. This change adds an advisory, audit notes and individual test records with links to logs, patches and workarounds. The separately submitted Salt fix removes obsolete permission entries when the formula runs. It doesn't clean up the policy after the documented removal procedure. The five documentation patches remain in the tracker.

4. The Salt formula creates the permission entries, so it is the right place to remove obsolete ones. Correcting the documentation alone would leave existing installations with the wrong permissions. The other documentation fixes stayed in the tracker because the audit prioritizes security fixes and problems users have reported.

5. I would check three things before merging:
   - The findings table says templates can reach only Fedora repositories and calls that finding confirmed. The supporting record says the opposite. Is the table quoting the incorrect documentation or stating the observed result?
   - The advisory says the documented revert removes the qube “and nothing else.” The accompanying record says it also resets GUI assignments. Does the advisory mean that it removes none of the policy files?
   - Do the linked logs and patches support the stated results, including the distinction between the 15 passing checks for the Salt fix and the unresolved removal case? I would also check that the reported test environments and untested cases agree across the pages.

6. I would have skimmed or skipped these sentences, particularly where the same information appears on several pages:

   - “The GUI domain is `sys-gui` or one of its variants.”
   - “The boundary is the Admin API policy in dom0, which the user restricted in pillar.”
   - “The precondition is the opt-in GUI domain, set up with the shipped pillar and then lowered to `ro`, or with the pillar key removed.”
   - “The pages come from the Qubes OS documentation at one commit.”
   - “Its host was overloaded for long stretches.”
   - “The first report covered this change and the revert.”
   - “The verifier refuted that part.”
   - “These are not findings, and nothing was sent for them:”
   - “The excerpt omits two unrelated sections: model counts from the finder's transcript and a style check of an unsent draft.”
   - “The IDs in the patch's example are made up.”
   - “The `-y` was added only to run without a prompt.”
   - “Nothing new was filed for it.”
   - “It was not sent upstream: it fixes documentation and has no security impact.”
   - “This is a note on a community guide, kept in this tracker.”
   - “KSM was on at the host, and nothing here depends on timing or memory.”
   - “Nothing else was changed.”
   - “Written with AI assistance.”

7. Yes. I would want to see the before-and-after results for the permission change and confirm which removal cases remain unresolved. There is no collapsed “Testing and verification” section in the supplied text, so I would follow the advisory's fix and revert test links instead.
