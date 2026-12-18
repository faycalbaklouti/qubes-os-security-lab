1. This rewrites 26 proof READMEs covering Qubes OS, Xen, Windows tools, TrenchBoot, Whonix and related projects. Each page explains what the tests demonstrated, which revision they covered and what happened upstream afterwards.

2. Maintainers and users reading the older proof pages could mistake a superseded fix for the current one. For example, the original Salt fix randomized the management qube's name, while the revised fix keeps the name and refuses to reuse an existing qube.

3. The pages lead with the observed failure and result, identify the tested revision, link later revisions, and distinguish live tests from harnesses and untested cases. They also record merged, withdrawn and outstanding changes. No implementation changes are included.

4. Keeping the historical results alongside links to newer tests lets readers check what was actually demonstrated without attributing those results to a different patch.

5. I'd check the revision links, commit identities and upstream status against the original records. Three points need particular attention:

   - The Salt workaround ends with “an existing qube with that name” immediately after describing the randomized name. Does it mean the original unsuffixed name?
   - The qubes-pass page says `master` returns success on decryption failure, although it also says the fix was merged. Does it mean the tested base commit?
   - The webcam #49 disclosure says every test ran on Qubes OS 4.3.2, while the lint checks ran in a Fedora container. Does “every test” exclude those checks?

6. I would have skimmed these sentences, particularly where they recur across pages:

   - “On 18 December the PR was open, with no review.”
   - “See Files for the live log.”
   - “Only lab host names, addresses and instance IDs were changed in the logs.”
   - “Paths refer to the test machine's scratch directories.”
   - “Both throwaway qubes and the temporary dom0 policy file were removed after the test.”
   - “The three qubes were removed after the run.”
   - “Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.”
   - “Written with AI assistance.”

7. No “Testing and verification” fold appears in the supplied text. The proof pages already show their results and limitations directly. I'd open the linked logs or the revised proof where the distinction between the tested and current versions matters.
