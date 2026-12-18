1. This updates 26 proof pages for Qubes OS and related projects. It explains what each test established, which revision it covered, and where to find the results for later revisions. Several pages also record fixes that failed testing or were withdrawn.

2. A maintainer following an older proof link can mistake a result for evidence about the current branch. For example, the first SecureDrop fix accepted a USB drive labelled `CLÉ`, but the revised fix rejects it. Readers can also mistake a harness result for a live Qubes test or an upstream bug for one affecting the shipped packages.

3. The change identifies the tested revisions, links to subsequent tests, and puts the observed results and limitations alongside the setup and logs. It distinguishes confirmed security problems from other bugs and records which fixes went upstream. It changes documentation only.

4. Keeping the original results and linking to newer ones lets readers check what was known when a patch was submitted without losing the evidence behind earlier reports.

5. I would check that the links to revised branches lead to the right test records and that the tables match the logs. Three things stood out:

   - The Whonix `replace-ips` page reports nine cases but lists eight result rows before the summary. Are the two file descriptor checks counted separately?
   - The Alpine page cites build results but says the build logs weren't published. Can those logs be recovered?
   - The Xen block page calls `6.18.64-1.qubes.fc41` the kernel Qubes ships “today.” Is that a statement about 12 December or 18 December?

6. I would have skipped these sentences, particularly where they recur across pages:

   - “The results match the table above.”
   - “Nothing here depends on timing or memory accounting.”
   - “Nothing here depends on timing or memory.”
   - “Only host names, addresses and instance IDs would be replaced for publication.”
   - “No claim in the mailed series was contradicted.”
   - “This checks that ordinary USB/IP use still works with the patches applied.”
   - “The throwaway qubes, template and policy file were removed afterwards.”

7. No section titled “Testing and verification” appears in the supplied text. The proof pages already show the results directly. I would open the linked revision records where the behavior changed, especially SecureDrop and USB/IP.
