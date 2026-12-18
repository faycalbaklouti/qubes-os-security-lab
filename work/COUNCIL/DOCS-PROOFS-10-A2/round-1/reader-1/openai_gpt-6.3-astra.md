1. This updates 26 proof pages covering Qubes OS, Whonix and related projects. It explains what each test demonstrated, which revision it tested, and where to find subsequent tests or corrections.

2. Someone reviewing an open pull request can mistake a test of an earlier revision for evidence about the current code. For example, the first SecureDrop test successfully exported a key to a drive labelled `CLÉ`, but the revised branch rejects that label.

3. The change identifies earlier test runs, links to newer results, and reorganizes the evidence into results, setup, limitations and supporting files. It also records withdrawn patches, unsuccessful tests and findings that weren't submitted upstream.

4. Keeping the original test records preserves the evidence behind earlier submissions. Linking to subsequent runs lets readers see which conclusions still hold without rewriting the history of the tests.

5. I'd check that the revision links point to the intended commits and that the reported results agree with the logs. Three points need clarification:
   - The Alpine page says interrupted runs aren't used for the results, then cites `raw/alpine-patched.attempt8-git-qube-not-created.log` for the firewall result. Which part finished before the interruption?
   - The qusal#148 introduction says an audio qube receives its clients' events, but the limitations say there was no running audio qube. The test established what the subscriber received.
   - The USB/IP page reports 2,000 successful racing unlinks alongside `discard_ok=1999/2000`. Does the remaining request count as a successful completion before cancellation?

6. I would have skipped these sentences, particularly where they recur across pages:
   - “The branch has been reworked since, as the top of this page says.”
   - “This live KVM run used Whonix on the Tor network.”
   - “The Qubes-Whonix results are above.”
   - “It is kept for completeness.”
   - “No claim in the mailed series was contradicted.”
   - “Both KVM hosts were full when this pass started.”
   - “Nothing here depends on timing or memory accounting.”
   - “Nothing here depends on timing or memory.”
   - “Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, other steps as in the table above.”
   - “Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.”
   - “Models used: text of this page revised on 18 Dec 2026 by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier text and steps by models this record does not name.”
   - “Written with AI assistance.”

7. No section titled “Testing and verification” is visible in the supplied text. The proof pages already show the results and limitations. I'd open the linked logs or revised test records to resolve the specific questions above.
