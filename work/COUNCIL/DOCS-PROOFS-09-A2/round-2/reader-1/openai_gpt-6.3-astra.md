1. This rewrites 26 proof READMEs covering Qubes OS, Xen, Windows tools, TrenchBoot, Whonix and community projects. It explains what each test demonstrated, which version it tested and what happened to the corresponding fix upstream.

2. Maintainers and users reading older proof pages can mistake a superseded patch for the current fix or assume a test covered more than it did. For example, the first Salt fix used random disposable names, while the current PR rejects an existing name. The original Windows installer fix also included cleanup that the current PR dropped.

3. The pages lead with the observed problem and result, identify the tested revision, link to newer records and give the upstream status as of 18 December 2026. They separate results, test setup, limitations and supporting files. They also acknowledge missing evidence, failed runs and withdrawn claims.

4. Keeping the original results alongside links to later revisions lets reviewers see exactly what was tested without attributing those results to different code. The tables make it easier to compare the shipped and patched versions.

5. I'd check that the revision links resolve and that the tested trees match the commits described. I'd also ask about four points:

   - The Xen audit headline says every affecting XSA was fixed, but four fixes were available only in `security-testing`. Can the headline make that distinction?
   - The Windows installer #102 table says the interrupted PR run behaved the same as the successful base run, but the paragraph below says it later timed out. Which result does the table cover?
   - The Whonix installer page says the hijack happens after UAC consent either way, although UAC was disabled throughout. Can it identify that as an inference?
   - Can the missing `qubes-pass` and `qubes-shared-folders` patches be recovered? Otherwise, keep the explicit limits on what can be verified.

6. These are the sentences I'd skim or skip, quoting repeated wording once:

   > The logs are in [logs/](logs/).

   > On 18 December the PR was open, with no review.

   > The columns are the shipped `4.19.6-7` and the same with `0308`.

   > The steps are the checkpoints of the guest.

   > The advisory above and the hypervisor audit call it `C-01`.

   > The first attempt of this run couldn't start the transient `%posttrans` unit by hand, because the helper stopped its timer first, which unloads the unit.

   > That attempt changed no keys, and the live log above is the rerun.

   > Other tests on the same shared machine left the dialog and windows in the middle of the screen.

   > These copies use short names for the qube and the test directory.

   > The three qubes were removed after the run.

   > Both throwaway qubes and the temporary dom0 policy file were removed after the test.

   > The logs are copied unchanged from the test run, apart from lab host names, addresses and instance IDs, and their paths point into the scratch directories of the test machine.

   > This is a functional test with no timing or memory measurements, so KSM doesn't affect the results.

   > That is why I used a plain Debian guest with a real tty1.

   > The code review of the current commit, by GPT 6.3 Astra, asked to drop the made-up message, then approved tree `259f669e` twice, the second time after the plan review.

   > Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.

   > Written with AI assistance.

7. There is no collapsed “Testing and verification” section in the supplied text. The proof pages already show the results and limitations directly. I'd follow the linked logs where a result is ambiguous or where the tested revision differs from the current PR.
