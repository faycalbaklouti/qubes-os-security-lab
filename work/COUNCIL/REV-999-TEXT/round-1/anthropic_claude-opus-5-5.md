BLOCKING: none

NON-BLOCKING:
- The proof link is still the placeholder `[Proof](<PROOF_URL>)` | Before posting, replace it with a commit permalink to the proof README. Check 9 of D6 then holds: every number on the page, including "8 s", "10 minutes", 3/3 and 0/3, appears in README.md.
- The cause and fix paragraph has an agency error (S3): "a `firewall.xml` it can't load only logs a warning". A file doesn't log anything | Rewrite as "qubesd now loads each qube's rules at start and logs a warning for a `firewall.xml` it can't load."
- "The timer no longer reloads the file, because a disposable has none." is looser than the commit message, and a reader can take "has none" to mean the disposable has no file, which hides the real danger | Use the commit's wording, which matches what the code does: "The timer now only calls `save()`, because reloading the file would lose a disposable's cloned rules."
- Tense and pronoun in "Only `Firewall.save()` started the timer that removes an expired rule. Rules now get it when loaded or cloned too." The first sentence describes behaviour in the past tense (S4). "it" points two clauses back to the timer, not to the previous main clause (W7) | Rewrite as "Only `Firewall.save()` starts the expiry timer, so rules loaded after a restart or cloned into a disposable never get one. Schedule it from `load()` and `clone()` too."
- The first sentence isn't parallel (S7): "if qubesd restarted before it expired, or in a disposable that inherited it" | Rewrite as "...if qubesd restarted before it expired, or if a disposable inherited it from its disposable template."
- The visible text has two results with different numbers: "10 minutes past expiry" in the grounds and "8 s after the rule expired" in the table. That breaks D1.3 (one example), and a reader will ask why the table doesn't show 10 minutes | Tie them together: "Shown on Qubes OS 4.3.2 for both cases (table below); after a qubesd restart, the qube's pings still got through 10 minutes after expiry." This also names who pinged (S3).
- The security grounds sentence "It controls only its own traffic, while the firewall qube enforces the rules from outside the qube." reads like a limitation, not like the boundary D4.1 asks for | Rewrite as "The firewall qube enforces the rules outside the qube's control, so the user's time limit is the boundary that fails."
- The reply's second sentence, "The diff is +111 -14 instead of +589 -26.", repeats what the PR page already shows. D5.2 says to include "nothing the diff already shows", and approved replies have a median of 13 words (PRS.md §5) | Drop the sentence and keep R1's first sentence only.
- The reply uses "arms the expiry timer", an informal verb where the code's own word is "schedule" (`_schedule_expire_rules`, W1/W3) | Replace "arms" with "schedules".
- The reply's place: the plan posts it top-level, but the rewrite answers Marek's review comment r4892618763 directly. D5.1 and ben on desktop-linux-manager#338 want replies in the thread they answer, because a reply outside the thread "makes it difficult to find" | Post the reply in thread https://github.com/QubesOS/qubes-core-admin/pull/999#discussion_r4892618763. Replying to an outdated thread is still allowed.
- The design differs from Marek's sketch: `save()` drops expired rules, while his sketch had `_expire_rules()` drop them and return the next expiry. The reply doesn't say why | Optionally add one clause with the reason, for example "so `save()` stays the only place that filters rules." Add it only if it is true of the final tree.
- The unit-test fold shows `branch tree under test: 8ec7b5cc... + working tree diff e3b0c44298fc1c14` and `run rev: 8ec7b5cc`. None of these matches the commit `b9dea620` on the PR, and e3b0c442 is the hash of an empty diff | Label 8ec7b5cc as the tree of `b9dea620`, or print the commit hash, and drop the empty-diff hash.
- In the stock regression fold, "'Exception in callback' lines: 3" sits above an excerpt that shows one such line, next to unrelated appmenus errors | Show the three counted lines or say that the excerpt is partial.
- The model line says "finding by an unrecorded model" | Keep it only if the lane records really lack the model. Otherwise name it, because the rule takes models from the records, never from memory.

CHOICE: Option A, tightened as above, with the table kept. It wins over B, C and D for four reasons.
- D2.1 step 3 wants the cause in one sentence and the change in behaviour terms in the PR itself.
- Repeating the commit body is the maintainers' own form here: "Body = commit %" is 55 for qubes-core-admin (PRS.md §2.2), and 41% across the project.
- B's "The commit message has the cause and the change." makes the text its own subject (T6). It saves only 18 words and leaves an odd mix of "see commit" and explanation. Option A answers Marek's two likely questions on the page: why the timer no longer reloads the file, and why his `test_006` changed.
- C drops the only visible evidence for the disposable path, which the old body had to admit was not shown live. D also drops the behaviour change that D2.3 requires.

For the reply: R1 with its second sentence removed and "schedules" instead of "arms", posted in the r4892618763 thread. That is R2's length with R1's content.

VERDICT: ready after the non-blocking changes
